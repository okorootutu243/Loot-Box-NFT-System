(define-data-var contract-admin principal tx-sender)
(define-data-var bundle-enabled bool true)

(define-map bundle-discounts uint uint)

(define-constant err-admin-only (err u400))
(define-constant err-invalid-quantity (err u401))
(define-constant err-insufficient-balance (err u402))
(define-constant err-bundle-disabled (err u403))

(map-set bundle-discounts u3 u5)
(map-set bundle-discounts u5 u10)
(map-set bundle-discounts u10 u20)
(map-set bundle-discounts u20 u30)

(define-private (get-discount-percentage (quantity uint))
    (if (>= quantity u20)
        u30
        (if (>= quantity u10)
            u20
            (if (>= quantity u5)
                u10
                (if (>= quantity u3)
                    u5
                    u0))))
)

(define-read-only (get-bundle-discount (quantity uint))
    (ok (default-to u0 (map-get? bundle-discounts quantity)))
)

(define-read-only (calculate-bundle-price (quantity uint))
    (let ((base-price (unwrap-panic (contract-call? .Loot-Box-NFT-System get-loot-box-price)))
          (total-base-price (* quantity base-price))
          (discount (get-discount-percentage quantity))
          (discount-amount (/ (* total-base-price discount) u100)))
        (ok (- total-base-price discount-amount))
    )
)

(define-public (purchase-bundle (quantity uint))
    (begin
        (asserts! (var-get bundle-enabled) err-bundle-disabled)
        (asserts! (and (> quantity u0) (<= quantity u50)) err-invalid-quantity)
        (let ((base-price (unwrap-panic (contract-call? .Loot-Box-NFT-System get-loot-box-price)))
              (total-base-price (* quantity base-price))
              (discount (get-discount-percentage quantity))
              (discount-amount (/ (* total-base-price discount) u100))
              (bundle-price (- total-base-price discount-amount)))
            (asserts! (>= (stx-get-balance tx-sender) bundle-price) err-insufficient-balance)
            (ok {quantity: quantity, total-paid: bundle-price, discount: discount})
        )
    )
)

(define-public (set-bundle-discount (quantity uint) (discount uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) err-admin-only)
        (asserts! (<= discount u100) err-invalid-quantity)
        (ok (map-set bundle-discounts quantity discount))
    )
)

(define-public (toggle-bundle-status)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) err-admin-only)
        (ok (var-set bundle-enabled (not (var-get bundle-enabled))))
    )
)
