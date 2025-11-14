;; Freelance Milestone Payments Contract
;; A decentralized escrow system for milestone-based freelance payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-project-not-found (err u101))
(define-constant err-milestone-not-found (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-transfer-failed (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-invalid-milestone (err u108))

;; Project status constants
(define-constant status-active "active")
(define-constant status-completed "completed")
(define-constant status-cancelled "cancelled")

;; Milestone status constants
(define-constant milestone-pending "pending")
(define-constant milestone-submitted "submitted")
(define-constant milestone-approved "approved")
(define-constant milestone-rejected "rejected")

;; Data Variables
(define-data-var project-counter uint u0)
(define-data-var milestone-counter uint u0)

;; Data Maps
(define-map projects
  { project-id: uint }
  {
    client: principal,
    freelancer: principal,
    total-amount: uint,
    paid-amount: uint,
    milestone-count: uint,
    milestones-completed: uint,
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint
  }
)

(define-map milestones
  { project-id: uint, milestone-id: uint }
  {
    description: (string-utf8 256),
    amount: uint,
    status: (string-ascii 20),
    deliverable-url: (optional (string-utf8 256)),
    submitted-at: (optional uint),
    approved-at: (optional uint),
    feedback: (optional (string-utf8 512))
  }
)

(define-map project-balances
  { project-id: uint }
  { balance: uint }
)

;; Private Functions
(define-private (is-project-client (project-id uint) (caller principal))
  (match (map-get? projects { project-id: project-id })
    project (is-eq (get client project) caller)
    false
  )
)

(define-private (is-project-freelancer (project-id uint) (caller principal))
  (match (map-get? projects { project-id: project-id })
    project (is-eq (get freelancer project) caller)
    false
  )
)

(define-private (get-project-balance (project-id uint))
  (default-to
    { balance: u0 }
    (map-get? project-balances { project-id: project-id })
  )
)

(define-private (update-project-balance (project-id uint) (new-balance uint))
  (begin
    (map-set project-balances
      { project-id: project-id }
      { balance: new-balance }
    )
    (ok true)
  )
)

(define-private (get-block-height-value)
  stacks-block-height
)

;; Read-Only Functions
(define-read-only (get-project (project-id uint))
  (ok (map-get? projects { project-id: project-id }))
)

(define-read-only (get-milestone (project-id uint) (milestone-id uint))
  (ok (map-get? milestones { project-id: project-id, milestone-id: milestone-id }))
)

(define-read-only (get-project-status (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (get status project))
    err-project-not-found
  )
)

(define-read-only (calculate-remaining-funds (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project
      (let
        (
          (total (get total-amount project))
          (paid (get paid-amount project))
        )
        (ok (- total paid))
      )
    err-project-not-found
  )
)

(define-read-only (get-balance (project-id uint))
  (ok (get balance (get-project-balance project-id)))
)

(define-read-only (is-milestone-approved (project-id uint) (milestone-id uint))
  (match (map-get? milestones { project-id: project-id, milestone-id: milestone-id })
    milestone (ok (is-eq (get status milestone) milestone-approved))
    err-milestone-not-found
  )
)

(define-read-only (get-milestones-completed (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (get milestones-completed project))
    err-project-not-found
  )
)

(define-read-only (get-total-milestone-count (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (get milestone-count project))
    err-project-not-found
  )
)

;; Public Functions
(define-public (create-project (project-id uint) (freelancer principal) (total-amount uint) (milestone-count uint))
  (let
    (
      (caller tx-sender)
      (current-height (get-block-height-value))
    )
    (asserts! (is-none (map-get? projects { project-id: project-id })) err-already-exists)
    (asserts! (> total-amount u0) err-invalid-amount)
    (asserts! (> milestone-count u0) err-invalid-milestone)
    (asserts! (not (is-eq caller freelancer)) err-not-authorized)
    
    (try! (stx-transfer? total-amount caller (as-contract tx-sender)))
    
    (map-set projects
      { project-id: project-id }
      {
        client: caller,
        freelancer: freelancer,
        total-amount: total-amount,
        paid-amount: u0,
        milestone-count: milestone-count,
        milestones-completed: u0,
        status: status-active,
        created-at: current-height,
        updated-at: current-height
      }
    )
    
    (map-set project-balances
      { project-id: project-id }
      { balance: total-amount }
    )
    
    (ok true)
  )
)

(define-public (add-milestone (project-id uint) (milestone-id uint) (description (string-utf8 256)) (amount uint))
  (let
    (
      (caller tx-sender)
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
    )
    (asserts! (is-eq (get client project) caller) err-not-authorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-none (map-get? milestones { project-id: project-id, milestone-id: milestone-id })) err-already-exists)
    
    (map-set milestones
      { project-id: project-id, milestone-id: milestone-id }
      {
        description: description,
        amount: amount,
        status: milestone-pending,
        deliverable-url: none,
        submitted-at: none,
        approved-at: none,
        feedback: none
      }
    )
    
    (ok true)
  )
)

(define-public (submit-milestone (project-id uint) (milestone-id uint) (deliverable-url (string-utf8 256)))
  (let
    (
      (caller tx-sender)
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (milestone (unwrap! (map-get? milestones { project-id: project-id, milestone-id: milestone-id }) err-milestone-not-found))
      (current-height (get-block-height-value))
    )
    (asserts! (is-eq (get freelancer project) caller) err-not-authorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    (asserts!
      (or
        (is-eq (get status milestone) milestone-pending)
        (is-eq (get status milestone) milestone-rejected)
      )
      err-invalid-status
    )
    
    (map-set milestones
      { project-id: project-id, milestone-id: milestone-id }
      (merge milestone {
        status: milestone-submitted,
        deliverable-url: (some deliverable-url),
        submitted-at: (some current-height),
        feedback: none
      })
    )
    
    (ok true)
  )
)

(define-public (approve-milestone (project-id uint) (milestone-id uint))
  (let
    (
      (caller tx-sender)
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (milestone (unwrap! (map-get? milestones { project-id: project-id, milestone-id: milestone-id }) err-milestone-not-found))
      (current-height (get-block-height-value))
      (payment-amount (get amount milestone))
      (current-balance (get balance (get-project-balance project-id)))
      (new-paid-amount (+ (get paid-amount project) payment-amount))
      (new-milestones-completed (+ (get milestones-completed project) u1))
      (new-status
        (if (is-eq new-milestones-completed (get milestone-count project))
          status-completed
          status-active
        )
      )
    )
    (asserts! (is-eq (get client project) caller) err-not-authorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    (asserts! (is-eq (get status milestone) milestone-submitted) err-invalid-status)
    (asserts! (>= current-balance payment-amount) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? payment-amount tx-sender (get freelancer project))))
    
    (map-set milestones
      { project-id: project-id, milestone-id: milestone-id }
      (merge milestone {
        status: milestone-approved,
        approved-at: (some current-height)
      })
    )
    
    (map-set project-balances
      { project-id: project-id }
      { balance: (- current-balance payment-amount) }
    )
    
    (map-set projects
      { project-id: project-id }
      (merge project {
        paid-amount: new-paid-amount,
        milestones-completed: new-milestones-completed,
        status: new-status,
        updated-at: current-height
      })
    )
    
    (ok true)
  )
)

(define-public (reject-milestone (project-id uint) (milestone-id uint) (feedback (string-utf8 512)))
  (let
    (
      (caller tx-sender)
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (milestone (unwrap! (map-get? milestones { project-id: project-id, milestone-id: milestone-id }) err-milestone-not-found))
    )
    (asserts! (is-eq (get client project) caller) err-not-authorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    (asserts! (is-eq (get status milestone) milestone-submitted) err-invalid-status)
    
    (map-set milestones
      { project-id: project-id, milestone-id: milestone-id }
      (merge milestone {
        status: milestone-rejected,
        feedback: (some feedback)
      })
    )
    
    (ok true)
  )
)

(define-public (cancel-project (project-id uint))
  (let
    (
      (caller tx-sender)
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (current-balance (get balance (get-project-balance project-id)))
      (current-height (get-block-height-value))
    )
    (asserts! (is-eq (get client project) caller) err-not-authorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    (asserts! (is-eq (get milestones-completed project) u0) err-invalid-status)
    
    (if (> current-balance u0)
      (try! (as-contract (stx-transfer? current-balance tx-sender caller)))
      true
    )
    
    (map-set projects
      { project-id: project-id }
      (merge project {
        status: status-cancelled,
        updated-at: current-height
      })
    )
    
    (map-set project-balances
      { project-id: project-id }
      { balance: u0 }
    )
    
    (ok true)
  )
)

(define-public (withdraw-excess-funds (project-id uint))
  (let
    (
      (caller tx-sender)
      (project (unwrap! (map-get? projects { project-id: project-id }) err-project-not-found))
      (current-balance (get balance (get-project-balance project-id)))
      (remaining-funds (unwrap! (calculate-remaining-funds project-id) err-project-not-found))
      (excess (if (> current-balance remaining-funds) (- current-balance remaining-funds) u0))
    )
    (asserts! (is-eq (get client project) caller) err-not-authorized)
    (asserts! (> excess u0) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? excess tx-sender caller)))
    
    (map-set project-balances
      { project-id: project-id }
      { balance: (- current-balance excess) }
    )
    
    (ok excess)
  )
)

;; title: milestone-escrow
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

