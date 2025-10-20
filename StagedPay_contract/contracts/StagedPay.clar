;; title: StagedPay
;; version: 1.0.0
;; summary: Multi-stage invoice payment system with conditional release triggers and performance metrics
;; description: A smart contract that enables staged payments for invoices with performance-based triggers

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-stage (err u104))
(define-constant err-stage-not-ready (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-already-paid (err u107))
(define-constant err-invoice-completed (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-transfer-failed (err u110))

;; Stage status constants
(define-constant status-pending u0)
(define-constant status-approved u1)
(define-constant status-paid u2)
(define-constant status-rejected u3)

;; data vars
;;
(define-data-var invoice-nonce uint u0)

;; data maps
;;

;; Invoice structure
(define-map invoices
    uint
    {
        client: principal,
        contractor: principal,
        total-amount: uint,
        paid-amount: uint,
        stage-count: uint,
        created-at: uint,
        completed: bool
    }
)

;; Individual stage structure
(define-map stages
    {invoice-id: uint, stage-id: uint}
    {
        amount: uint,
        description: (string-ascii 256),
        status: uint,
        trigger-condition: (string-ascii 128),
        approved-at: (optional uint),
        paid-at: (optional uint),
        performance-score: (optional uint)  ;; Score out of 100
    }
)

;; Performance metrics for invoices
(define-map invoice-metrics
    uint
    {
        avg-performance-score: uint,
        on-time-stages: uint,
        total-stages-completed: uint,
        client-satisfaction: (optional uint)
    }
)

;; public functions
;;

;; Create a new invoice with multiple stages
(define-public (create-invoice (contractor principal) (total-amount uint) (stage-count uint))
    (let
        (
            (invoice-id (+ (var-get invoice-nonce) u1))
        )
        (asserts! (> total-amount u0) err-invalid-amount)
        (asserts! (> stage-count u0) err-invalid-stage)

        (map-set invoices invoice-id
            {
                client: tx-sender,
                contractor: contractor,
                total-amount: total-amount,
                paid-amount: u0,
                stage-count: stage-count,
                created-at: stacks-block-height,
                completed: false
            }
        )

        (map-set invoice-metrics invoice-id
            {
                avg-performance-score: u0,
                on-time-stages: u0,
                total-stages-completed: u0,
                client-satisfaction: none
            }
        )

        (var-set invoice-nonce invoice-id)
        (ok invoice-id)
    )
)

;; Add a stage to an invoice
(define-public (add-stage
    (invoice-id uint)
    (stage-id uint)
    (amount uint)
    (description (string-ascii 256))
    (trigger-condition (string-ascii 128))
)
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get client invoice)) err-unauthorized)
        (asserts! (not (get completed invoice)) err-invoice-completed)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= stage-id (get stage-count invoice)) err-invalid-stage)

        (asserts! (is-none (map-get? stages {invoice-id: invoice-id, stage-id: stage-id})) err-already-exists)

        (map-set stages {invoice-id: invoice-id, stage-id: stage-id}
            {
                amount: amount,
                description: description,
                status: status-pending,
                trigger-condition: trigger-condition,
                approved-at: none,
                paid-at: none,
                performance-score: none
            }
        )
        (ok true)
    )
)

;; Approve a stage (contractor submits completion, client approves)
(define-public (approve-stage (invoice-id uint) (stage-id uint) (performance-score uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (stage (unwrap! (map-get? stages {invoice-id: invoice-id, stage-id: stage-id}) err-not-found))
        )
        (asserts! (is-eq tx-sender (get client invoice)) err-unauthorized)
        (asserts! (is-eq (get status stage) status-pending) err-stage-not-ready)
        (asserts! (<= performance-score u100) err-invalid-amount)

        (map-set stages {invoice-id: invoice-id, stage-id: stage-id}
            (merge stage {
                status: status-approved,
                approved-at: (some stacks-block-height),
                performance-score: (some performance-score)
            })
        )

        (ok true)
    )
)

;; Release payment for an approved stage
(define-public (release-payment (invoice-id uint) (stage-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (stage (unwrap! (map-get? stages {invoice-id: invoice-id, stage-id: stage-id}) err-not-found))
            (stage-amount (get amount stage))
        )
        (asserts! (is-eq tx-sender (get client invoice)) err-unauthorized)
        (asserts! (is-eq (get status stage) status-approved) err-stage-not-ready)

        ;; Transfer STX from client to contractor
        (unwrap! (stx-transfer? stage-amount tx-sender (get contractor invoice)) err-transfer-failed)

        ;; Update stage status
        (map-set stages {invoice-id: invoice-id, stage-id: stage-id}
            (merge stage {
                status: status-paid,
                paid-at: (some stacks-block-height)
            })
        )

        ;; Update invoice paid amount
        (map-set invoices invoice-id
            (merge invoice {
                paid-amount: (+ (get paid-amount invoice) stage-amount)
            })
        )

        ;; Check if invoice is complete
        (if (is-eq (+ (get paid-amount invoice) stage-amount) (get total-amount invoice))
            (map-set invoices invoice-id
                (merge invoice {
                    completed: true,
                    paid-amount: (+ (get paid-amount invoice) stage-amount)
                })
            )
            false
        )

        (ok true)
    )
)

;; Reject a stage
(define-public (reject-stage (invoice-id uint) (stage-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (stage (unwrap! (map-get? stages {invoice-id: invoice-id, stage-id: stage-id}) err-not-found))
        )
        (asserts! (is-eq tx-sender (get client invoice)) err-unauthorized)
        (asserts! (is-eq (get status stage) status-pending) err-stage-not-ready)

        (map-set stages {invoice-id: invoice-id, stage-id: stage-id}
            (merge stage {
                status: status-rejected
            })
        )

        (ok true)
    )
)

;; Set client satisfaction score for completed invoice
(define-public (set-client-satisfaction (invoice-id uint) (satisfaction-score uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (metrics (unwrap! (map-get? invoice-metrics invoice-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get client invoice)) err-unauthorized)
        (asserts! (get completed invoice) err-invoice-completed)
        (asserts! (<= satisfaction-score u100) err-invalid-amount)

        (map-set invoice-metrics invoice-id
            (merge metrics {
                client-satisfaction: (some satisfaction-score)
            })
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
    (map-get? invoices invoice-id)
)

;; Get stage details
(define-read-only (get-stage (invoice-id uint) (stage-id uint))
    (map-get? stages {invoice-id: invoice-id, stage-id: stage-id})
)

;; Get invoice metrics
(define-read-only (get-invoice-metrics (invoice-id uint))
    (map-get? invoice-metrics invoice-id)
)

;; Get current invoice nonce
(define-read-only (get-invoice-nonce)
    (var-get invoice-nonce)
)

;; Calculate invoice completion percentage
(define-read-only (get-completion-percentage (invoice-id uint))
    (match (map-get? invoices invoice-id)
        invoice
        (if (> (get total-amount invoice) u0)
            (ok (/ (* (get paid-amount invoice) u100) (get total-amount invoice)))
            err-invalid-amount
        )
        err-not-found
    )
)

;; Update metrics when a stage is paid
(define-public (update-metrics-after-payment (invoice-id uint))
    (let
        (
            (metrics (unwrap! (map-get? invoice-metrics invoice-id) err-not-found))
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get client invoice)) err-unauthorized)

        (map-set invoice-metrics invoice-id
            (merge metrics {
                total-stages-completed: (+ (get total-stages-completed metrics) u1)
            })
        )
        (ok true)
    )
)

;; private functions
;;
