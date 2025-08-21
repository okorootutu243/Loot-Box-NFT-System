(impl-trait .sip009-nft-trait.sip009-nft-trait)

(define-non-fungible-token loot-box-nft uint)

(define-data-var last-token-id uint u0)
(define-data-var contract-owner principal tx-sender)
(define-data-var loot-box-price uint u1000000)

(define-map token-metadata uint {
    name: (string-ascii 256),
    rarity: (string-ascii 16),
    image: (string-ascii 256),
    attributes: (string-ascii 512)
})

(define-map loot-boxes uint {
    creator: principal,
    opened: bool,
    block-created: uint
})

(define-constant rarity-weights (list 
    {rarity: "common", weight: u60, reward: u100000}
    {rarity: "rare", weight: u25, reward: u500000}
    {rarity: "epic", weight: u12, reward: u2000000}
    {rarity: "legendary", weight: u3, reward: u10000000}
))

(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-exists (err u102))
(define-constant err-token-not-found (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-box-already-opened (err u105))
(define-constant err-box-not-found (err u106))

(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
    (ok none)
)

(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? loot-box-nft token-id))
)

(define-read-only (get-token-metadata (token-id uint))
    (map-get? token-metadata token-id)
)

(define-read-only (get-loot-box-info (box-id uint))
    (map-get? loot-boxes box-id)
)

(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)

(define-read-only (get-loot-box-price)
    (ok (var-get loot-box-price))
)

(define-private (generate-random-seed (box-id uint))
    (let ((block-hash (unwrap-panic (get-stacks-block-info? id-header-hash (- stacks-block-height u1))))
          (sender-hash (hash160 (unwrap-panic (to-consensus-buff? tx-sender)))))
        (+ (mod (buff-to-uint-be (unwrap-panic (as-max-len? block-hash u16))) u1000000)
           (mod (buff-to-uint-be (unwrap-panic (as-max-len? sender-hash u16))) u1000000)
           box-id
           stacks-block-height))
)

(define-private (determine-rarity (random-value uint))
    (let ((normalized-random (mod random-value u100)))
        (if (<= normalized-random u60)
            {rarity: "common", reward: u100000}
            (if (<= normalized-random u85)
                {rarity: "rare", reward: u500000}
                (if (<= normalized-random u97)
                    {rarity: "epic", reward: u2000000}
                    {rarity: "legendary", reward: u10000000}))))
)

(define-private (create-nft-metadata (rarity-info (tuple (rarity (string-ascii 16)) (reward uint))))
    {
        name: (concat "Loot Box NFT #" (int-to-ascii (to-int (+ (var-get last-token-id) u1)))),
        rarity: (get rarity rarity-info),
        image: (concat "https://api.lootbox.nft/image/" (get rarity rarity-info)),
        attributes: (concat (concat "rarity:" (get rarity rarity-info)) (concat ",reward:" (int-to-ascii (to-int (get reward rarity-info)))))
    }
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-token-owner)
        (asserts! (is-some (nft-get-owner? loot-box-nft token-id)) err-token-not-found)
        (nft-transfer? loot-box-nft token-id sender recipient)
    )
)

(define-public (create-loot-box)
    (let ((token-id (+ (var-get last-token-id) u1))
          (box-price (var-get loot-box-price)))
        (asserts! (>= (stx-get-balance tx-sender) box-price) err-insufficient-balance)
        (try! (stx-transfer? box-price tx-sender (var-get contract-owner)))
        (try! (nft-mint? loot-box-nft token-id tx-sender))
        (map-set loot-boxes token-id {
            creator: tx-sender,
            opened: false,
            block-created: stacks-block-height
        })
        (var-set last-token-id token-id)
        (ok token-id)
    )
)

(define-public (open-loot-box (box-id uint))
    (let ((box-info (unwrap! (map-get? loot-boxes box-id) err-box-not-found))
          (token-owner (unwrap! (nft-get-owner? loot-box-nft box-id) err-token-not-found)))
        (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
        (asserts! (is-eq (get opened box-info) false) err-box-already-opened)
        (let ((random-seed (generate-random-seed box-id))
              (rarity-result (determine-rarity random-seed))
              (metadata (create-nft-metadata rarity-result)))
            (map-set token-metadata box-id metadata)
            (map-set loot-boxes box-id (merge box-info {opened: true}))
            (and (> (get reward rarity-result) u0)
                 (is-ok (stx-transfer? (get reward rarity-result) (var-get contract-owner) tx-sender)))
            (ok {
                token-id: box-id,
                rarity: (get rarity rarity-result),
                reward: (get reward rarity-result),
                metadata: metadata
            })
        )
    )
)

(define-public (set-loot-box-price (new-price uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (ok (var-set loot-box-price new-price))
    )
)

(define-public (set-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (ok (var-set contract-owner new-owner))
    )
)

(define-public (withdraw-funds (amount uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (stx-transfer? amount (as-contract tx-sender) tx-sender)
    )
)

(define-read-only (get-random-preview (box-id uint))
    (let ((random-seed (generate-random-seed box-id)))
        (ok {
            seed: random-seed,
            normalized: (mod random-seed u100),
            predicted-rarity: (get rarity (determine-rarity random-seed))
        })
    )
)

