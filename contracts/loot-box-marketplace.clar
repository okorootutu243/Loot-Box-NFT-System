(define-data-var listing-fee uint u50000)
(define-data-var next-listing-id uint u1)
(define-data-var marketplace-owner principal tx-sender)

(define-map listings uint {
    seller: principal,
    box-id: uint,
    price: uint,
    active: bool,
    created-at: uint
})

(define-map user-listings principal (list 20 uint))

(define-constant err-not-owner (err u200))
(define-constant err-listing-not-found (err u201))
(define-constant err-listing-inactive (err u202))
(define-constant err-insufficient-balance (err u203))
(define-constant err-not-box-owner (err u204))
(define-constant err-invalid-price (err u205))

(define-read-only (get-listing (listing-id uint))
    (map-get? listings listing-id)
)

(define-read-only (get-user-listings (user principal))
    (default-to (list) (map-get? user-listings user))
)

(define-read-only (get-listing-fee)
    (ok (var-get listing-fee))
)

(define-public (create-listing (box-id uint) (price uint))
    (let ((listing-id (var-get next-listing-id))
          (fee (var-get listing-fee))
          (box-owner (contract-call? .Loot-Box-NFT-System get-owner box-id)))
        (asserts! (> price u0) err-invalid-price)
        (asserts! (is-ok box-owner) err-not-box-owner)
        (asserts! (is-some (unwrap-panic box-owner)) err-not-box-owner)
        (asserts! (is-eq (some tx-sender) (unwrap-panic box-owner)) err-not-box-owner)
        (asserts! (>= (stx-get-balance tx-sender) fee) err-insufficient-balance)
        (try! (stx-transfer? fee tx-sender (var-get marketplace-owner)))
        (map-set listings listing-id {
            seller: tx-sender,
            box-id: box-id,
            price: price,
            active: true,
            created-at: stacks-block-height
        })
        (let ((current-listings (get-user-listings tx-sender)))
            (map-set user-listings tx-sender 
                (unwrap-panic (as-max-len? (append current-listings listing-id) u20))))
        (var-set next-listing-id (+ listing-id u1))
        (ok listing-id)
    )
)

(define-public (purchase-listing (listing-id uint))
    (let ((listing (unwrap! (map-get? listings listing-id) err-listing-not-found)))
        (asserts! (get active listing) err-listing-inactive)
        (asserts! (>= (stx-get-balance tx-sender) (get price listing)) err-insufficient-balance)
        (try! (stx-transfer? (get price listing) tx-sender (get seller listing)))
        (try! (contract-call? .Loot-Box-NFT-System transfer (get box-id listing) (get seller listing) tx-sender))
        (map-set listings listing-id (merge listing {active: false}))
        (ok (get box-id listing))
    )
)

(define-public (cancel-listing (listing-id uint))
    (let ((listing (unwrap! (map-get? listings listing-id) err-listing-not-found)))
        (asserts! (is-eq tx-sender (get seller listing)) err-not-owner)
        (asserts! (get active listing) err-listing-inactive)
        (map-set listings listing-id (merge listing {active: false}))
        (ok true)
    )
)

(define-public (set-listing-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender (var-get marketplace-owner)) err-not-owner)
        (ok (var-set listing-fee new-fee))
    )
)
