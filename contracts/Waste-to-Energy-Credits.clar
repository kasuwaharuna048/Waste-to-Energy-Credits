(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_INSUFFICIENT_BALANCE (err u102))
(define-constant ERR_FACILITY_NOT_REGISTERED (err u103))
(define-constant ERR_FACILITY_ALREADY_REGISTERED (err u104))
(define-constant ERR_INVALID_WASTE_TYPE (err u105))
(define-constant ERR_ORDER_NOT_FOUND (err u106))
(define-constant ERR_ORDER_ALREADY_FILLED (err u107))
(define-constant ERR_INSUFFICIENT_CREDITS (err u108))
(define-constant ERR_INVALID_PRICE (err u109))
(define-constant ERR_EMPTY_BATCH (err u110))
(define-constant ERR_BATCH_TOO_LARGE (err u111))
(define-constant BATCH_MAX_SIZE u50)

(define-map facilities
    principal
    {
        name: (string-ascii 50),
        capacity: uint,
        efficiency-rating: uint,
        total-waste-processed: uint,
        total-credits-generated: uint,
        is-active: bool,
    }
)

(define-map credit-balances
    principal
    uint
)

(define-map waste-processing-records
    uint
    {
        facility: principal,
        waste-type: (string-ascii 20),
        amount: uint,
        energy-generated: uint,
        credits-awarded: uint,
        processing-date: uint,
        verified: bool,
    }
)

(define-map trading-orders
    uint
    {
        seller: principal,
        credits-amount: uint,
        price-per-credit: uint,
        is-active: bool,
        created-at: uint,
    }
)

(define-data-var next-record-id uint u1)
(define-data-var next-order-id uint u1)
(define-data-var total-credits-issued uint u0)
(define-data-var total-energy-generated uint u0)
(define-data-var credit-rate uint u100)

(define-read-only (get-facility-info (facility principal))
    (map-get? facilities facility)
)

(define-read-only (get-credit-balance (account principal))
    (default-to u0 (map-get? credit-balances account))
)

(define-read-only (get-processing-record (record-id uint))
    (map-get? waste-processing-records record-id)
)

(define-read-only (get-trading-order (order-id uint))
    (map-get? trading-orders order-id)
)

(define-read-only (get-contract-stats)
    {
        total-credits-issued: (var-get total-credits-issued),
        total-energy-generated: (var-get total-energy-generated),
        next-record-id: (var-get next-record-id),
        next-order-id: (var-get next-order-id),
    }
)

(define-read-only (get-credit-rate)
    (var-get credit-rate)
)

(define-public (register-facility
        (name (string-ascii 50))
        (capacity uint)
        (efficiency-rating uint)
    )
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (> capacity u0) ERR_INVALID_AMOUNT)
        (asserts! (and (>= efficiency-rating u1) (<= efficiency-rating u100))
            ERR_INVALID_AMOUNT
        )
        (asserts! (is-none (map-get? facilities tx-sender))
            ERR_FACILITY_ALREADY_REGISTERED
        )
        (map-set facilities tx-sender {
            name: name,
            capacity: capacity,
            efficiency-rating: efficiency-rating,
            total-waste-processed: u0,
            total-credits-generated: u0,
            is-active: true,
        })
        (ok true)
    )
)

(define-public (process-waste
        (waste-type (string-ascii 20))
        (amount uint)
    )
    (let (
            (facility-data (unwrap! (map-get? facilities tx-sender) ERR_FACILITY_NOT_REGISTERED))
            (energy-generated (calculate-energy-output amount (get efficiency-rating facility-data)))
            (credits-to-award (calculate-credits energy-generated))
            (current-record-id (var-get next-record-id))
            (current-balance (get-credit-balance tx-sender))
        )
        (asserts! (get is-active facility-data) ERR_NOT_AUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (is-valid-waste-type waste-type) ERR_INVALID_WASTE_TYPE)

        (map-set waste-processing-records current-record-id {
            facility: tx-sender,
            waste-type: waste-type,
            amount: amount,
            energy-generated: energy-generated,
            credits-awarded: credits-to-award,
            processing-date: stacks-block-height,
            verified: false,
        })

        (map-set facilities tx-sender
            (merge facility-data {
                total-waste-processed: (+ (get total-waste-processed facility-data) amount),
                total-credits-generated: (+ (get total-credits-generated facility-data) credits-to-award),
            })
        )

        (map-set credit-balances tx-sender (+ current-balance credits-to-award))
        (var-set next-record-id (+ current-record-id u1))
        (var-set total-credits-issued
            (+ (var-get total-credits-issued) credits-to-award)
        )
        (var-set total-energy-generated
            (+ (var-get total-energy-generated) energy-generated)
        )

        (ok current-record-id)
    )
)

(define-public (verify-processing-record (record-id uint))
    (let ((record (unwrap! (map-get? waste-processing-records record-id)
            ERR_ORDER_NOT_FOUND
        )))
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (not (get verified record)) ERR_ORDER_ALREADY_FILLED)

        (map-set waste-processing-records record-id
            (merge record { verified: true })
        )
        (ok true)
    )
)

(define-public (create-sell-order
        (credits-amount uint)
        (price-per-credit uint)
    )
    (let (
            (current-balance (get-credit-balance tx-sender))
            (order-id (var-get next-order-id))
        )
        (asserts! (> credits-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (> price-per-credit u0) ERR_INVALID_PRICE)
        (asserts! (>= current-balance credits-amount) ERR_INSUFFICIENT_CREDITS)

        (map-set trading-orders order-id {
            seller: tx-sender,
            credits-amount: credits-amount,
            price-per-credit: price-per-credit,
            is-active: true,
            created-at: stacks-block-height,
        })

        (map-set credit-balances tx-sender (- current-balance credits-amount))
        (var-set next-order-id (+ order-id u1))

        (ok order-id)
    )
)

(define-public (buy-credits
        (order-id uint)
        (credits-amount uint)
    )
    (let (
            (order (unwrap! (map-get? trading-orders order-id) ERR_ORDER_NOT_FOUND))
            (total-cost (* credits-amount (get price-per-credit order)))
            (seller-balance (get-credit-balance (get seller order)))
            (buyer-balance (get-credit-balance tx-sender))
        )
        (asserts! (get is-active order) ERR_ORDER_ALREADY_FILLED)
        (asserts! (>= (get credits-amount order) credits-amount)
            ERR_INSUFFICIENT_CREDITS
        )
        (asserts! (> credits-amount u0) ERR_INVALID_AMOUNT)

        (try! (stx-transfer? total-cost tx-sender (get seller order)))

        (map-set credit-balances tx-sender (+ buyer-balance credits-amount))

        (if (is-eq (get credits-amount order) credits-amount)
            (map-set trading-orders order-id (merge order { is-active: false }))
            (map-set trading-orders order-id
                (merge order { credits-amount: (- (get credits-amount order) credits-amount) })
            )
        )

        (ok true)
    )
)

(define-public (cancel-sell-order (order-id uint))
    (let (
            (order (unwrap! (map-get? trading-orders order-id) ERR_ORDER_NOT_FOUND))
            (seller-balance (get-credit-balance tx-sender))
        )
        (asserts! (is-eq tx-sender (get seller order)) ERR_NOT_AUTHORIZED)
        (asserts! (get is-active order) ERR_ORDER_ALREADY_FILLED)

        (map-set trading-orders order-id (merge order { is-active: false }))

        (map-set credit-balances tx-sender
            (+ seller-balance (get credits-amount order))
        )

        (ok true)
    )
)

(define-public (redeem-credits (credits-amount uint))
    (let ((current-balance (get-credit-balance tx-sender)))
        (asserts! (> credits-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= current-balance credits-amount) ERR_INSUFFICIENT_CREDITS)

        (map-set credit-balances tx-sender (- current-balance credits-amount))
        (var-set total-credits-issued
            (- (var-get total-credits-issued) credits-amount)
        )

        (ok true)
    )
)

(define-public (transfer-credits
        (recipient principal)
        (amount uint)
    )
    (let (
            (sender-balance (get-credit-balance tx-sender))
            (recipient-balance (get-credit-balance recipient))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)

        (map-set credit-balances tx-sender (- sender-balance amount))
        (map-set credit-balances recipient (+ recipient-balance amount))

        (ok true)
    )
)

(define-public (set-credit-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (> new-rate u0) ERR_INVALID_AMOUNT)
        (var-set credit-rate new-rate)
        (ok true)
    )
)

(define-private (calculate-energy-output
        (waste-amount uint)
        (efficiency uint)
    )
    (* waste-amount efficiency)
)

(define-private (calculate-credits (energy-generated uint))
    (/ energy-generated (var-get credit-rate))
)

(define-data-var batch-facility principal CONTRACT_OWNER)
(define-data-var batch-efficiency uint u0)

(define-private (process-entry-fold
        (entry {
            waste-type: (string-ascii 20),
            amount: uint,
        })
        (state {
            total-waste: uint,
            total-energy: uint,
            total-credits: uint,
            current-id: uint,
        })
    )
    (let (
            (waste-type (get waste-type entry))
            (amount (get amount entry))
            (efficiency (var-get batch-efficiency))
            (energy (calculate-energy-output amount efficiency))
            (credits (calculate-credits energy))
            (record-id (get current-id state))
        )
        (map-set waste-processing-records record-id {
            facility: (var-get batch-facility),
            waste-type: waste-type,
            amount: amount,
            energy-generated: energy,
            credits-awarded: credits,
            processing-date: stacks-block-height,
            verified: false,
        })
        {
            total-waste: (+ (get total-waste state) amount),
            total-energy: (+ (get total-energy state) energy),
            total-credits: (+ (get total-credits state) credits),
            current-id: (+ record-id u1),
        }
    )
)

(define-public (process-waste-batch
        (waste-type-1 (string-ascii 20))
        (amount-1 uint)
        (waste-type-2 (string-ascii 20))
        (amount-2 uint)
        (waste-type-3 (string-ascii 20))
        (amount-3 uint)
    )
    (let (
            (facility-data (unwrap! (map-get? facilities tx-sender) ERR_FACILITY_NOT_REGISTERED))
            (entries (list
                {
                    waste-type: waste-type-1,
                    amount: amount-1,
                }
                {
                    waste-type: waste-type-2,
                    amount: amount-2,
                }
                {
                    waste-type: waste-type-3,
                    amount: amount-3,
                }
            ))
            (valid-entries (filter is-entry-valid entries))
        )
        (asserts! (get is-active facility-data) ERR_NOT_AUTHORIZED)
        (asserts! (> (len valid-entries) u0) ERR_EMPTY_BATCH)
        (var-set batch-facility tx-sender)
        (var-set batch-efficiency (get efficiency-rating facility-data))
        (let (
                (start-id (var-get next-record-id))
                (result (fold process-entry-fold valid-entries {
                    total-waste: u0,
                    total-energy: u0,
                    total-credits: u0,
                    current-id: start-id,
                }))
                (current-balance (get-credit-balance tx-sender))
            )
            (map-set facilities tx-sender
                (merge facility-data {
                    total-waste-processed: (+ (get total-waste-processed facility-data)
                        (get total-waste result)
                    ),
                    total-credits-generated: (+ (get total-credits-generated facility-data)
                        (get total-credits result)
                    ),
                })
            )
            (map-set credit-balances tx-sender
                (+ current-balance (get total-credits result))
            )
            (var-set next-record-id (get current-id result))
            (var-set total-credits-issued
                (+ (var-get total-credits-issued) (get total-credits result))
            )
            (var-set total-energy-generated
                (+ (var-get total-energy-generated) (get total-energy result))
            )
            (ok (get current-id result))
        )
    )
)

(define-private (is-entry-valid (entry {
    waste-type: (string-ascii 20),
    amount: uint,
}))
    (and
        (> (get amount entry) u0)
        (is-valid-waste-type (get waste-type entry))
    )
)

(define-private (is-valid-waste-type (waste-type (string-ascii 20)))
    (or
        (is-eq waste-type "organic")
        (or
            (is-eq waste-type "plastic")
            (or
                (is-eq waste-type "paper")
                (or
                    (is-eq waste-type "metal")
                    (is-eq waste-type "mixed")
                )
            )
        )
    )
)
