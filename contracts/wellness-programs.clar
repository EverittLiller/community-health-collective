;; Wellness Programs Contract
;; Coordinates community wellness programs with participation tracking and peer support

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-PROGRAM-NOT-FOUND (err u201))
(define-constant ERR-ALREADY-ENROLLED (err u202))
(define-constant ERR-NOT-ENROLLED (err u203))
(define-constant ERR-INVALID-PROGRAM (err u204))
(define-constant ERR-INVALID-METRIC (err u205))
(define-constant ERR-INSUFFICIENT-RESOURCES (err u206))
(define-constant ERR-PEER-CONNECTION-EXISTS (err u207))
(define-constant MIN-RESOURCE-AMOUNT u100000)
(define-constant MAX-PARTICIPANTS-PER-PROGRAM u1000)

;; Data Variables
(define-data-var program-nonce uint u0)
(define-data-var total-programs uint u0)
(define-data-var total-participants uint u0)
(define-data-var total-resources-allocated uint u0)

;; Data Maps
(define-map programs
  uint
  {
    name: (string-ascii 50),
    program-type: (string-ascii 30),
    creator: principal,
    created-at: uint,
    resource-pool: uint,
    participant-count: uint,
    is-active: bool
  }
)

(define-map program-enrollments
  { program-id: uint, participant: principal }
  {
    enrolled-at: uint,
    participation-count: uint,
    last-activity: uint,
    is-active: bool
  }
)

(define-map participation-records
  { program-id: uint, participant: principal, activity-id: uint }
  {
    activity-description: (string-ascii 100),
    recorded-at: uint,
    duration-minutes: uint,
    verified: bool
  }
)

(define-map health-metrics
  { program-id: uint, participant: principal, metric-id: uint }
  {
    metric-type: (string-ascii 30),
    metric-value: uint,
    recorded-at: uint,
    improvement-score: uint
  }
)

(define-map peer-connections
  { member1: principal, member2: principal }
  {
    connected-at: uint,
    program-id: uint,
    connection-type: (string-ascii 30),
    is-active: bool
  }
)

;; Read-only functions
(define-read-only (get-program-info (program-id uint))
  (ok (map-get? programs program-id))
)

(define-read-only (get-enrollment-info (program-id uint) (participant principal))
  (ok (map-get? program-enrollments { program-id: program-id, participant: participant }))
)

(define-read-only (get-total-programs)
  (ok (var-get total-programs))
)

(define-read-only (get-total-participants)
  (ok (var-get total-participants))
)

(define-read-only (is-enrolled (program-id uint) (participant principal))
  (ok (is-some (map-get? program-enrollments { program-id: program-id, participant: participant })))
)

(define-read-only (get-participation-record (program-id uint) (participant principal) (activity-id uint))
  (ok (map-get? participation-records { program-id: program-id, participant: participant, activity-id: activity-id }))
)

(define-read-only (get-health-metric (program-id uint) (participant principal) (metric-id uint))
  (ok (map-get? health-metrics { program-id: program-id, participant: participant, metric-id: metric-id }))
)

(define-read-only (get-peer-connection (member1 principal) (member2 principal))
  (ok (map-get? peer-connections { member1: member1, member2: member2 }))
)

;; Public functions
(define-public (create-program (name (string-ascii 50)) (program-type (string-ascii 30)) (initial-resources uint))
  (let
    (
      (new-program-id (var-get program-nonce))
      (caller tx-sender)
    )
    (asserts! (>= initial-resources MIN-RESOURCE-AMOUNT) ERR-INSUFFICIENT-RESOURCES)
    
    ;; Transfer initial resources to contract
    (try! (stx-transfer? initial-resources caller (as-contract tx-sender)))
    
    ;; Create program
    (map-set programs new-program-id {
      name: name,
      program-type: program-type,
      creator: caller,
      created-at: stacks-block-height,
      resource-pool: initial-resources,
      participant-count: u0,
      is-active: true
    })
    
    ;; Update counters
    (var-set program-nonce (+ new-program-id u1))
    (var-set total-programs (+ (var-get total-programs) u1))
    (var-set total-resources-allocated (+ (var-get total-resources-allocated) initial-resources))
    
    (ok new-program-id)
  )
)

(define-public (join-program (program-id uint))
  (let
    (
      (caller tx-sender)
      (program-data (unwrap! (map-get? programs program-id) ERR-PROGRAM-NOT-FOUND))
      (existing-enrollment (map-get? program-enrollments { program-id: program-id, participant: caller }))
    )
    (asserts! (get is-active program-data) ERR-INVALID-PROGRAM)
    (asserts! (is-none existing-enrollment) ERR-ALREADY-ENROLLED)
    (asserts! (< (get participant-count program-data) MAX-PARTICIPANTS-PER-PROGRAM) ERR-INVALID-PROGRAM)
    
    ;; Enroll participant
    (map-set program-enrollments
      { program-id: program-id, participant: caller }
      {
        enrolled-at: stacks-block-height,
        participation-count: u0,
        last-activity: stacks-block-height,
        is-active: true
      }
    )
    
    ;; Update program participant count
    (map-set programs program-id (merge program-data {
      participant-count: (+ (get participant-count program-data) u1)
    }))
    
    (var-set total-participants (+ (var-get total-participants) u1))
    
    (ok true)
  )
)

(define-public (record-participation (program-id uint) (activity-description (string-ascii 100)) (duration-minutes uint))
  (let
    (
      (caller tx-sender)
      (enrollment-data (unwrap! (map-get? program-enrollments { program-id: program-id, participant: caller }) ERR-NOT-ENROLLED))
      (activity-id (get participation-count enrollment-data))
    )
    (asserts! (get is-active enrollment-data) ERR-NOT-AUTHORIZED)
    
    ;; Record participation
    (map-set participation-records
      { program-id: program-id, participant: caller, activity-id: activity-id }
      {
        activity-description: activity-description,
        recorded-at: stacks-block-height,
        duration-minutes: duration-minutes,
        verified: true
      }
    )
    
    ;; Update enrollment data
    (map-set program-enrollments
      { program-id: program-id, participant: caller }
      (merge enrollment-data {
        participation-count: (+ activity-id u1),
        last-activity: stacks-block-height
      })
    )
    
    (ok activity-id)
  )
)

(define-public (track-health-metric (program-id uint) (metric-type (string-ascii 30)) (metric-value uint) (improvement-score uint))
  (let
    (
      (caller tx-sender)
      (enrollment-data (unwrap! (map-get? program-enrollments { program-id: program-id, participant: caller }) ERR-NOT-ENROLLED))
      (metric-id (get participation-count enrollment-data))
    )
    (asserts! (get is-active enrollment-data) ERR-NOT-AUTHORIZED)
    
    ;; Record health metric
    (map-set health-metrics
      { program-id: program-id, participant: caller, metric-id: metric-id }
      {
        metric-type: metric-type,
        metric-value: metric-value,
        recorded-at: stacks-block-height,
        improvement-score: improvement-score
      }
    )
    
    (ok metric-id)
  )
)

(define-public (allocate-resources (program-id uint) (recipient principal) (amount uint))
  (let
    (
      (program-data (unwrap! (map-get? programs program-id) ERR-PROGRAM-NOT-FOUND))
      (enrollment-data (unwrap! (map-get? program-enrollments { program-id: program-id, participant: recipient }) ERR-NOT-ENROLLED))
    )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get creator program-data))) ERR-NOT-AUTHORIZED)
    (asserts! (>= (get resource-pool program-data) amount) ERR-INSUFFICIENT-RESOURCES)
    
    ;; Transfer resources to recipient
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    
    ;; Update program resource pool
    (map-set programs program-id (merge program-data {
      resource-pool: (- (get resource-pool program-data) amount)
    }))
    
    (ok true)
  )
)

(define-public (connect-peers (peer principal) (program-id uint) (connection-type (string-ascii 30)))
  (let
    (
      (caller tx-sender)
      (enrollment1 (unwrap! (map-get? program-enrollments { program-id: program-id, participant: caller }) ERR-NOT-ENROLLED))
      (enrollment2 (unwrap! (map-get? program-enrollments { program-id: program-id, participant: peer }) ERR-NOT-ENROLLED))
      (existing-connection (map-get? peer-connections { member1: caller, member2: peer }))
    )
    (asserts! (is-none existing-connection) ERR-PEER-CONNECTION-EXISTS)
    
    ;; Create peer connection
    (map-set peer-connections
      { member1: caller, member2: peer }
      {
        connected-at: stacks-block-height,
        program-id: program-id,
        connection-type: connection-type,
        is-active: true
      }
    )
    
    (ok true)
  )
)

(define-public (add-program-resources (program-id uint) (amount uint))
  (let
    (
      (caller tx-sender)
      (program-data (unwrap! (map-get? programs program-id) ERR-PROGRAM-NOT-FOUND))
    )
    (asserts! (> amount u0) ERR-INSUFFICIENT-RESOURCES)
    
    ;; Transfer resources to contract
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    
    ;; Update program resource pool
    (map-set programs program-id (merge program-data {
      resource-pool: (+ (get resource-pool program-data) amount)
    }))
    
    (var-set total-resources-allocated (+ (var-get total-resources-allocated) amount))
    
    (ok true)
  )
)

(define-public (deactivate-program (program-id uint))
  (let
    (
      (program-data (unwrap! (map-get? programs program-id) ERR-PROGRAM-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get creator program-data))) ERR-NOT-AUTHORIZED)
    
    (map-set programs program-id (merge program-data { is-active: false }))
    (ok true)
  )
)

(define-public (leave-program (program-id uint))
  (let
    (
      (caller tx-sender)
      (enrollment-data (unwrap! (map-get? program-enrollments { program-id: program-id, participant: caller }) ERR-NOT-ENROLLED))
    )
    (map-set program-enrollments
      { program-id: program-id, participant: caller }
      (merge enrollment-data { is-active: false })
    )
    (ok true)
  )
)

;; title: wellness-programs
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

