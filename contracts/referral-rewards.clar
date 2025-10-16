(define-data-var referral-reward uint u250000)
(define-data-var referee-reward uint u150000)
(define-data-var max-referrals-per-user uint u50)
(define-data-var contract-admin principal tx-sender)

(define-map referral-links principal {
    referrer: principal,
    registered-at: uint,
    has-purchased: bool
})

(define-map referrer-stats principal {
    total-referrals: uint,
    active-referrals: uint,
    total-earned: uint
})

(define-constant err-admin-only (err u300))
(define-constant err-already-registered (err u301))
(define-constant err-self-referral (err u302))
(define-constant err-referral-not-found (err u303))
(define-constant err-already-purchased (err u304))
(define-constant err-max-referrals-reached (err u305))

(define-read-only (get-referrer (user principal))
    (map-get? referral-links user)
)

(define-read-only (get-referrer-stats (referrer principal))
    (default-to {total-referrals: u0, active-referrals: u0, total-earned: u0}
        (map-get? referrer-stats referrer))
)

(define-read-only (get-reward-amounts)
    (ok {referral-reward: (var-get referral-reward), referee-reward: (var-get referee-reward)})
)

(define-public (register-referral (referrer principal))
    (let ((existing-link (map-get? referral-links tx-sender))
          (referrer-data (get-referrer-stats referrer)))
        (asserts! (is-none existing-link) err-already-registered)
        (asserts! (not (is-eq tx-sender referrer)) err-self-referral)
        (asserts! (< (get total-referrals referrer-data) (var-get max-referrals-per-user)) 
            err-max-referrals-reached)
        (map-set referral-links tx-sender {
            referrer: referrer,
            registered-at: stacks-block-height,
            has-purchased: false
        })
        (map-set referrer-stats referrer {
            total-referrals: (+ (get total-referrals referrer-data) u1),
            active-referrals: (get active-referrals referrer-data),
            total-earned: (get total-earned referrer-data)
        })
        (ok true)
    )
)

(define-public (claim-referral-rewards)
    (let ((link-data (unwrap! (map-get? referral-links tx-sender) err-referral-not-found))
          (referrer (get referrer link-data))
          (referrer-data (get-referrer-stats referrer)))
        (asserts! (not (get has-purchased link-data)) err-already-purchased)
        (map-set referral-links tx-sender (merge link-data {has-purchased: true}))
        (map-set referrer-stats referrer {
            total-referrals: (get total-referrals referrer-data),
            active-referrals: (+ (get active-referrals referrer-data) u1),
            total-earned: (+ (get total-earned referrer-data) (var-get referral-reward))
        })
        (try! (as-contract (stx-transfer? (var-get referral-reward) tx-sender referrer)))
        (try! (as-contract (stx-transfer? (var-get referee-reward) tx-sender tx-sender)))
        (ok {referrer-reward: (var-get referral-reward), referee-reward: (var-get referee-reward)})
    )
)

(define-public (set-reward-amounts (new-referral-reward uint) (new-referee-reward uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) err-admin-only)
        (var-set referral-reward new-referral-reward)
        (var-set referee-reward new-referee-reward)
        (ok true)
    )
)
