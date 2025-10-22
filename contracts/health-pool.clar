;; Health Pool Contract
;; Manages community health insurance pool with shared risk and preventive care incentives

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-CLAIM-NOT-FOUND (err u105))
(define-constant ERR-CLAIM-ALREADY-PROCESSED (err u106))
(define-constant ERR-INVALID-CLAIM (err u107))
(define-constant MIN-CONTRIBUTION u1000000)
(define-constant MAX-CLAIM-AMOUNT u10000000)
(define-constant WELLNESS-REWARD-RATE u100)

;; Data Variables
(define-data-var pool-balance uint u0)
(define-data-var total-members uint u0)
(define-data-var claim-nonce uint u0)
(define-data-var total-claims-paid uint u0)
(define-data-var total-wellness-rewards uint u0)

;; Data Maps
(define-map members
  principal
  {
    total-contributed: uint,
    joined-at: uint,
    preventive-care-count: uint,
    wellness-rewards-earned: uint,
    is-active: bool
  }
)

(define-map claims
  uint
  {
    claimant: principal,
    amount: uint,
    claim-type: (string-ascii 50),
    submitted-at: uint,
    processed: bool,
    approved: bool
  }
)

(define-map preventive-care-activities
  { member: principal, activity-id: uint }
  {
    activity-type: (string-ascii 50),
    recorded-at: uint,
    verified: bool
  }
)

;; Read-only functions
(define-read-only (get-pool-balance)
  (ok (var-get pool-balance))
)

(define-read-only (get-total-members)
  (ok (var-get total-members))
)

(define-read-only (get-member-info (member principal))
  (ok (map-get? members member))
)

(define-read-only (get-claim-info (claim-id uint))
  (ok (map-get? claims claim-id))
)

(define-read-only (get-member-contributions (member principal))
  (ok (get total-contributed (default-to 
    { total-contributed: u0, joined-at: u0, preventive-care-count: u0, wellness-rewards-earned: u0, is-active: false }
    (map-get? members member))))
)

(define-read-only (get-total-claims-paid)
  (ok (var-get total-claims-paid))
)

(define-read-only (is-member (account principal))
  (ok (is-some (map-get? members account)))
)

;; Public functions
(define-public (join-pool (initial-contribution uint))
  (let
    (
      (caller tx-sender)
      (existing-member (map-get? members caller))
    )
    (asserts! (is-none existing-member) ERR-ALREADY-MEMBER)
    (asserts! (>= initial-contribution MIN-CONTRIBUTION) ERR-INVALID-AMOUNT)
    
    ;; Transfer contribution to contract
    (try! (stx-transfer? initial-contribution caller (as-contract tx-sender)))
    
    ;; Add member to pool
    (map-set members caller {
      total-contributed: initial-contribution,
      joined-at: stacks-block-height,
      preventive-care-count: u0,
      wellness-rewards-earned: u0,
      is-active: true
    })
    
    ;; Update pool stats
    (var-set pool-balance (+ (var-get pool-balance) initial-contribution))
    (var-set total-members (+ (var-get total-members) u1))
    
    (ok true)
  )
)

(define-public (contribute-to-pool (amount uint))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Transfer contribution
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    
    ;; Update member contribution
    (map-set members caller (merge member-data {
      total-contributed: (+ (get total-contributed member-data) amount)
    }))
    
    ;; Update pool balance
    (var-set pool-balance (+ (var-get pool-balance) amount))
    
    (ok true)
  )
)

(define-public (submit-claim (amount uint) (claim-type (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
      (new-claim-id (var-get claim-nonce))
    )
    (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)
    (asserts! (and (> amount u0) (<= amount MAX-CLAIM-AMOUNT)) ERR-INVALID-AMOUNT)
    
    ;; Record claim
    (map-set claims new-claim-id {
      claimant: caller,
      amount: amount,
      claim-type: claim-type,
      submitted-at: stacks-block-height,
      processed: false,
      approved: false
    })
    
    (var-set claim-nonce (+ new-claim-id u1))
    
    (ok new-claim-id)
  )
)

(define-public (process-claim (claim-id uint) (approve bool))
  (let
    (
      (claim-data (unwrap! (map-get? claims claim-id) ERR-CLAIM-NOT-FOUND))
      (claimant (get claimant claim-data))
      (claim-amount (get amount claim-data))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (get processed claim-data)) ERR-CLAIM-ALREADY-PROCESSED)
    
    ;; Update claim status
    (map-set claims claim-id (merge claim-data {
      processed: true,
      approved: approve
    }))
    
    ;; If approved, pay the claim
    (if approve
      (begin
        (asserts! (>= (var-get pool-balance) claim-amount) ERR-INSUFFICIENT-FUNDS)
        (try! (as-contract (stx-transfer? claim-amount tx-sender claimant)))
        (var-set pool-balance (- (var-get pool-balance) claim-amount))
        (var-set total-claims-paid (+ (var-get total-claims-paid) claim-amount))
        (ok true)
      )
      (ok true)
    )
  )
)

(define-public (verify-preventive-care (activity-type (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
      (activity-count (get preventive-care-count member-data))
      (reward-amount (/ (get total-contributed member-data) WELLNESS-REWARD-RATE))
    )
    (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)
    
    ;; Record preventive care activity
    (map-set preventive-care-activities
      { member: caller, activity-id: activity-count }
      {
        activity-type: activity-type,
        recorded-at: stacks-block-height,
        verified: true
      }
    )
    
    ;; Update member data with increased count and rewards
    (map-set members caller (merge member-data {
      preventive-care-count: (+ activity-count u1),
      wellness-rewards-earned: (+ (get wellness-rewards-earned member-data) reward-amount)
    }))
    
    (var-set total-wellness-rewards (+ (var-get total-wellness-rewards) reward-amount))
    
    (ok reward-amount)
  )
)

(define-public (distribute-wellness-reward (recipient principal) (amount uint))
  (let
    (
      (member-data (unwrap! (map-get? members recipient) ERR-NOT-MEMBER))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (>= (var-get pool-balance) amount) ERR-INSUFFICIENT-FUNDS)
    (asserts! (<= amount (get wellness-rewards-earned member-data)) ERR-INVALID-AMOUNT)
    
    ;; Transfer reward
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    
    ;; Update pool balance
    (var-set pool-balance (- (var-get pool-balance) amount))
    
    (ok true)
  )
)

(define-public (deactivate-membership)
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
    )
    (map-set members caller (merge member-data { is-active: false }))
    (ok true)
  )
)

(define-public (reactivate-membership)
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
    )
    (map-set members caller (merge member-data { is-active: true }))
    (ok true)
  )
)

;; title: health-pool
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

