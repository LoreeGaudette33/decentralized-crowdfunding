;; Campaign Manager Contract
;; Creates campaigns, collects contributions, and automates refunds if goals aren't met

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-campaign-ended (err u104))
(define-constant err-campaign-active (err u105))
(define-constant err-goal-not-met (err u106))
(define-constant err-goal-met (err u107))
(define-constant err-already-claimed (err u108))
(define-constant err-no-contribution (err u109))
(define-constant err-already-refunded (err u110))
(define-constant err-invalid-deadline (err u111))
(define-constant err-not-creator (err u112))

;; Data Variables
(define-data-var campaign-nonce uint u0)

;; Data Maps
(define-map campaigns
  { campaign-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    goal: uint,
    deadline: uint,
    total-raised: uint,
    claimed: bool,
    active: bool
  }
)

(define-map contributions
  { campaign-id: uint, contributor: principal }
  { amount: uint, refunded: bool }
)

(define-map campaign-contributors
  { campaign-id: uint, contributor: principal }
  { contributed: bool }
)

(define-map contributor-campaigns
  { contributor: principal, campaign-id: uint }
  { exists: bool }
)

;; Read-only functions
(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

(define-read-only (get-contribution (campaign-id uint) (contributor principal))
  (map-get? contributions { campaign-id: campaign-id, contributor: contributor })
)

(define-read-only (get-campaign-nonce)
  (ok (var-get campaign-nonce))
)

(define-read-only (is-campaign-successful (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (ok (>= (get total-raised campaign) (get goal campaign)))
    (err err-not-found)
  )
)

(define-read-only (is-campaign-ended (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (ok (>= stacks-block-height (get deadline campaign)))
    (err err-not-found)
  )
)

(define-read-only (get-campaign-status (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
      (ok {
        active: (get active campaign),
        ended: (>= stacks-block-height (get deadline campaign)),
        goal-met: (>= (get total-raised campaign) (get goal campaign)),
        total-raised: (get total-raised campaign),
        goal: (get goal campaign),
        deadline: (get deadline campaign)
      })
    (err err-not-found)
  )
)

(define-read-only (can-claim-funds (campaign-id uint) (claimer principal))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
      (ok (and
        (is-eq claimer (get creator campaign))
        (not (get claimed campaign))
        (>= stacks-block-height (get deadline campaign))
        (>= (get total-raised campaign) (get goal campaign))
      ))
    (err err-not-found)
  )
)

(define-read-only (can-claim-refund (campaign-id uint) (contributor principal))
  (let (
    (campaign-data (unwrap! (map-get? campaigns { campaign-id: campaign-id }) (err err-not-found)))
    (contribution-data (unwrap! (map-get? contributions { campaign-id: campaign-id, contributor: contributor }) (err err-no-contribution)))
  )
    (ok (and
      (>= stacks-block-height (get deadline campaign-data))
      (< (get total-raised campaign-data) (get goal campaign-data))
      (not (get refunded contribution-data))
      (> (get amount contribution-data) u0)
    ))
  )
)

;; Public functions
(define-public (create-campaign (title (string-ascii 100)) (description (string-ascii 500)) (goal uint) (duration uint))
  (let (
    (campaign-id (var-get campaign-nonce))
    (deadline (+ stacks-block-height duration))
  )
    (asserts! (> goal u0) err-invalid-amount)
    (asserts! (> duration u0) err-invalid-deadline)
    (asserts! (<= duration u52560) err-invalid-deadline) ;; Max 1 year (assuming ~10 min blocks)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        goal: goal,
        deadline: deadline,
        total-raised: u0,
        claimed: false,
        active: true
      }
    )
    
    (var-set campaign-nonce (+ campaign-id u1))
    (ok campaign-id)
  )
)

(define-public (contribute (campaign-id uint) (amount uint))
  (let (
    (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    (existing-contribution (default-to { amount: u0, refunded: false }
      (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender })))
  )
    (asserts! (get active campaign) err-campaign-ended)
    (asserts! (< stacks-block-height (get deadline campaign)) err-campaign-ended)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX from contributor to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update contribution record
    (map-set contributions
      { campaign-id: campaign-id, contributor: tx-sender }
      {
        amount: (+ (get amount existing-contribution) amount),
        refunded: false
      }
    )
    
    ;; Track contributor
    (map-set campaign-contributors
      { campaign-id: campaign-id, contributor: tx-sender }
      { contributed: true }
    )
    
    ;; Update campaign total
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { total-raised: (+ (get total-raised campaign) amount) })
    )
    
    (ok true)
  )
)

(define-public (claim-funds (campaign-id uint))
  (let (
    (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator campaign)) err-not-creator)
    (asserts! (not (get claimed campaign)) err-already-claimed)
    (asserts! (>= stacks-block-height (get deadline campaign)) err-campaign-active)
    (asserts! (>= (get total-raised campaign) (get goal campaign)) err-goal-not-met)
    
    ;; Mark as claimed
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { claimed: true, active: false })
    )
    
    ;; Transfer funds to creator
    (try! (as-contract (stx-transfer? (get total-raised campaign) tx-sender (get creator campaign))))
    
    (ok (get total-raised campaign))
  )
)

(define-public (claim-refund (campaign-id uint))
  (let (
    (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    (contribution (unwrap! (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender }) err-no-contribution))
  )
    (asserts! (>= stacks-block-height (get deadline campaign)) err-campaign-active)
    (asserts! (< (get total-raised campaign) (get goal campaign)) err-goal-met)
    (asserts! (not (get refunded contribution)) err-already-refunded)
    (asserts! (> (get amount contribution) u0) err-invalid-amount)
    
    ;; Mark as refunded
    (map-set contributions
      { campaign-id: campaign-id, contributor: tx-sender }
      (merge contribution { refunded: true })
    )
    
    ;; Transfer refund to contributor
    (try! (as-contract (stx-transfer? (get amount contribution) tx-sender tx-sender)))
    
    (ok (get amount contribution))
  )
)

(define-public (cancel-campaign (campaign-id uint))
  (let (
    (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator campaign)) err-not-creator)
    (asserts! (get active campaign) err-campaign-ended)
    (asserts! (< stacks-block-height (get deadline campaign)) err-campaign-ended)
    
    ;; Deactivate campaign
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { active: false })
    )
    
    (ok true)
  )
)

;; title: campaign-manager
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

