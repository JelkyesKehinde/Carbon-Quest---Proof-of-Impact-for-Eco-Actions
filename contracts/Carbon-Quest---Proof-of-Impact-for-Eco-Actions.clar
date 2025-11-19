(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-funds (err u101))
(define-constant err-action-not-found (err u102))
(define-constant err-already-verified (err u103))
(define-constant err-verification-failed (err u104))
(define-constant err-insufficient-reputation (err u105))
(define-constant err-listing-not-found (err u106))
(define-constant err-invalid-price (err u107))
(define-constant err-own-listing (err u108))
(define-constant err-listing-expired (err u109))
(define-constant staking-reward-rate u5)
(define-constant referral-bonus u10)

(define-data-var total-actions uint u0)
(define-data-var total-carbon-credits uint u0)
(define-data-var next-listing-id uint u1)
(define-data-var total-trading-volume uint u0)
(define-data-var platform-fees-collected uint u0)

(define-map eco-actions
     uint
     {
         user: principal,
         action-type: (string-ascii 20),
         impact-points: uint,
         carbon-credits: uint,
         timestamp: uint,
         verified: bool,
         verification-hash: (optional (buff 32)),
     }
 )

(define-map user-profiles
     principal
     {
         total-impact-points: uint,
         total-carbon-credits: uint,
         reputation-score: uint,
         actions-count: uint,
         verified-actions: uint,
     }
 )

(define-map action-types
     (string-ascii 20)
     {
         base-points: uint,
         base-carbon-credits: uint,
         verification-required: bool,
     }
 )

(define-map verifier-status
     principal
     bool
 )

(define-map marketplace-listings
     uint
     {
         seller: principal,
         amount: uint,
         price-per-credit: uint,
         total-price: uint,
         created-at: uint,
         expires-at: uint,
         active: bool,
     }
 )

(define-map staking-records
     principal
     {
         amount: uint,
         start-block: uint,
         duration-blocks: uint,
         claimed-rewards: uint,
     }
 )

(define-map user-referrers principal principal)

(define-public (initialize-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set action-types "tree-planting" {
            base-points: u100,
            base-carbon-credits: u50,
            verification-required: true,
        })
        (map-set action-types "solar-energy" {
            base-points: u75,
            base-carbon-credits: u40,
            verification-required: true,
        })
        (map-set action-types "recycling" {
            base-points: u25,
            base-carbon-credits: u10,
            verification-required: false,
        })
        (map-set action-types "bike-commute" {
            base-points: u20,
            base-carbon-credits: u8,
            verification-required: false,
        })
        (map-set action-types "energy-save" {
            base-points: u30,
            base-carbon-credits: u15,
            verification-required: false,
        })
        (map-set verifier-status contract-owner true)
        (ok true)
    )
)

(define-public (add-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set verifier-status verifier true)
        (ok true)
    )
)

(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-delete verifier-status verifier)
        (ok true)
    )
)

(define-public (set-referrer (referrer principal))
    (begin
        (asserts! (not (is-eq tx-sender referrer)) err-owner-only)
        (map-set user-referrers tx-sender referrer)
        (ok true)
    )
)

(define-public (register-eco-action
        (action-type (string-ascii 20))
        (multiplier uint)
    )
    (let (
            (action-id (+ (var-get total-actions) u1))
            (action-info (unwrap! (map-get? action-types action-type) err-action-not-found))
            (impact-points (* (get base-points action-info) multiplier))
            (carbon-credits (* (get base-carbon-credits action-info) multiplier))
            (current-profile (default-to {
                total-impact-points: u0,
                total-carbon-credits: u0,
                reputation-score: u0,
                actions-count: u0,
                verified-actions: u0,
            }
                (map-get? user-profiles tx-sender)
            ))
            (is-first-action (is-eq (get actions-count current-profile) u0))
        )
        (map-set eco-actions action-id {
            user: tx-sender,
            action-type: action-type,
            impact-points: impact-points,
            carbon-credits: carbon-credits,
            timestamp: stacks-block-height,
            verified: (not (get verification-required action-info)),
            verification-hash: none,
        })
        (map-set user-profiles tx-sender {
            total-impact-points: (+ (get total-impact-points current-profile)
                (if (not (get verification-required action-info))
                    impact-points
                    u0
                )),
            total-carbon-credits: (+ (get total-carbon-credits current-profile)
                (if (not (get verification-required action-info))
                    carbon-credits
                    u0
                )),
            reputation-score: (calculate-reputation (+ (get actions-count current-profile) u1)
                (+ (get verified-actions current-profile)
                    (if (not (get verification-required action-info))
                        u1
                        u0
                    ))
            ),
            actions-count: (+ (get actions-count current-profile) u1),
            verified-actions: (+ (get verified-actions current-profile)
                (if (not (get verification-required action-info))
                    u1
                    u0
                )),
        })
        (var-set total-actions action-id)
        (if (not (get verification-required action-info))
            (var-set total-carbon-credits
                (+ (var-get total-carbon-credits) carbon-credits)
            )
            true
        )
        (if (and is-first-action (is-some (map-get? user-referrers tx-sender)))
            (let ((referrer (unwrap-panic (map-get? user-referrers tx-sender)))
                  (referrer-profile (default-to {
                      total-impact-points: u0,
                      total-carbon-credits: u0,
                      reputation-score: u0,
                      actions-count: u0,
                      verified-actions: u0,
                  } (map-get? user-profiles referrer)))
                  (user-profile (unwrap-panic (map-get? user-profiles tx-sender))))
                (map-set user-profiles tx-sender (merge user-profile { total-carbon-credits: (+ (get total-carbon-credits user-profile) referral-bonus) }))
                (map-set user-profiles referrer (merge referrer-profile { total-carbon-credits: (+ (get total-carbon-credits referrer-profile) referral-bonus) }))
                (var-set total-carbon-credits (+ (var-get total-carbon-credits) (* referral-bonus u2)))
            )
            true
        )
        (ok action-id)
    )
)

(define-public (verify-action
        (action-id uint)
        (verification-hash (buff 32))
    )
    (let (
            (action (unwrap! (map-get? eco-actions action-id) err-action-not-found))
            (verifier-authorized (default-to false (map-get? verifier-status tx-sender)))
            (current-profile (default-to {
                total-impact-points: u0,
                total-carbon-credits: u0,
                reputation-score: u0,
                actions-count: u0,
                verified-actions: u0,
            }
                (map-get? user-profiles (get user action))
            ))
        )
        (asserts! verifier-authorized err-verification-failed)
        (asserts! (not (get verified action)) err-already-verified)
        (map-set eco-actions action-id
            (merge action {
                verified: true,
                verification-hash: (some verification-hash),
            })
        )
        (map-set user-profiles (get user action) {
            total-impact-points: (+ (get total-impact-points current-profile)
                (get impact-points action)
            ),
            total-carbon-credits: (+ (get total-carbon-credits current-profile)
                (get carbon-credits action)
            ),
            reputation-score: (calculate-reputation (get actions-count current-profile)
                (+ (get verified-actions current-profile) u1)
            ),
            actions-count: (get actions-count current-profile),
            verified-actions: (+ (get verified-actions current-profile) u1),
        })
        (var-set total-carbon-credits
            (+ (var-get total-carbon-credits) (get carbon-credits action))
        )
        (ok true)
    )
)

(define-public (transfer-carbon-credits
        (recipient principal)
        (amount uint)
    )
    (let (
            (sender-profile (unwrap! (map-get? user-profiles tx-sender) err-insufficient-funds))
            (recipient-profile (default-to {
                total-impact-points: u0,
                total-carbon-credits: u0,
                reputation-score: u0,
                actions-count: u0,
                verified-actions: u0,
            }
                (map-get? user-profiles recipient)
            ))
        )
        (asserts! (>= (get total-carbon-credits sender-profile) amount)
            err-insufficient-funds
        )
        (map-set user-profiles tx-sender
            (merge sender-profile { total-carbon-credits: (- (get total-carbon-credits sender-profile) amount) })
        )
        (map-set user-profiles recipient
            (merge recipient-profile { total-carbon-credits: (+ (get total-carbon-credits recipient-profile) amount) })
        )
        (ok true)
    )
)

(define-public (redeem-impact-tokens (amount uint))
    (let ((user-profile (unwrap! (map-get? user-profiles tx-sender) err-insufficient-funds)))
        (asserts! (>= (get total-impact-points user-profile) amount)
            err-insufficient-funds
        )
        (asserts! (>= (get reputation-score user-profile) u50)
            err-insufficient-reputation
        )
        (map-set user-profiles tx-sender
            (merge user-profile { total-impact-points: (- (get total-impact-points user-profile) amount) })
        )
        (ok true)
    )
)

(define-public (create-marketplace-listing
        (amount uint)
        (price-per-credit uint)
        (duration-blocks uint)
    )
    (let (
            (listing-id (var-get next-listing-id))
            (seller-profile (unwrap! (map-get? user-profiles tx-sender) err-insufficient-funds))
            (total-price (* amount price-per-credit))
        )
        (asserts! (> amount u0) err-invalid-price)
        (asserts! (> price-per-credit u0) err-invalid-price)
        (asserts! (>= (get total-carbon-credits seller-profile) amount) err-insufficient-funds)
        (map-set marketplace-listings listing-id {
            seller: tx-sender,
            amount: amount,
            price-per-credit: price-per-credit,
            total-price: total-price,
            created-at: stacks-block-height,
            expires-at: (+ stacks-block-height duration-blocks),
            active: true,
        })
        (map-set user-profiles tx-sender
            (merge seller-profile { total-carbon-credits: (- (get total-carbon-credits seller-profile) amount) })
        )
        (var-set next-listing-id (+ listing-id u1))
        (ok listing-id)
    )
)

(define-public (cancel-marketplace-listing (listing-id uint))
    (let (
            (listing (unwrap! (map-get? marketplace-listings listing-id) err-listing-not-found))
            (seller-profile (unwrap! (map-get? user-profiles tx-sender) err-insufficient-funds))
        )
        (asserts! (is-eq (get seller listing) tx-sender) err-own-listing)
        (asserts! (get active listing) err-listing-not-found)
        (map-set marketplace-listings listing-id (merge listing { active: false }))
        (map-set user-profiles tx-sender
            (merge seller-profile { total-carbon-credits: (+ (get total-carbon-credits seller-profile) (get amount listing)) })
        )
        (ok true)
    )
)

(define-public (purchase-from-marketplace (listing-id uint))
    (let (
            (listing (unwrap! (map-get? marketplace-listings listing-id) err-listing-not-found))
            (buyer-profile (default-to {
                total-impact-points: u0,
                total-carbon-credits: u0,
                reputation-score: u0,
                actions-count: u0,
                verified-actions: u0,
            } (map-get? user-profiles tx-sender)))
            (seller-profile (unwrap! (map-get? user-profiles (get seller listing)) err-insufficient-funds))
            (platform-fee (/ (get total-price listing) u100))
            (seller-payment (- (get total-price listing) platform-fee))
        )
        (asserts! (get active listing) err-listing-not-found)
        (asserts! (not (is-eq (get seller listing) tx-sender)) err-own-listing)
        (asserts! (<= stacks-block-height (get expires-at listing)) err-listing-expired)
        (try! (stx-transfer? (get total-price listing) tx-sender (get seller listing)))
        (map-set marketplace-listings listing-id (merge listing { active: false }))
        (map-set user-profiles tx-sender
            (merge buyer-profile { total-carbon-credits: (+ (get total-carbon-credits buyer-profile) (get amount listing)) })
        )
        (var-set total-trading-volume (+ (var-get total-trading-volume) (get total-price listing)))
        (var-set platform-fees-collected (+ (var-get platform-fees-collected) platform-fee))
        (ok true)
    )
)

(define-public (stake-carbon-credits (amount uint) (duration-blocks uint))
    (let ((user-profile (unwrap! (map-get? user-profiles tx-sender) err-insufficient-funds)))
        (asserts! (>= (get total-carbon-credits user-profile) amount) err-insufficient-funds)
        (asserts! (> duration-blocks u0) err-invalid-price)
        (map-set user-profiles tx-sender (merge user-profile { total-carbon-credits: (- (get total-carbon-credits user-profile) amount) }))
        (map-set staking-records tx-sender {
            amount: amount,
            start-block: stacks-block-height,
            duration-blocks: duration-blocks,
            claimed-rewards: u0,
        })
        (ok true)
    )
)

(define-public (unstake-carbon-credits)
    (let ((stake (unwrap! (map-get? staking-records tx-sender) err-action-not-found))
          (user-profile (unwrap! (map-get? user-profiles tx-sender) err-insufficient-funds))
          (elapsed-blocks (- stacks-block-height (get start-block stake)))
          (reward (if (>= elapsed-blocks (get duration-blocks stake))
                      (/ (* (get amount stake) staking-reward-rate) u100)
                      u0))
          (total-return (+ (get amount stake) reward (- (get claimed-rewards stake)))))
        (asserts! (>= elapsed-blocks (get duration-blocks stake)) err-listing-expired)
        (map-set user-profiles tx-sender (merge user-profile { total-carbon-credits: (+ (get total-carbon-credits user-profile) total-return) }))
        (map-delete staking-records tx-sender)
        (ok total-return)
    )
)

(define-public (claim-staking-rewards)
    (let ((stake (unwrap! (map-get? staking-records tx-sender) err-action-not-found))
          (user-profile (unwrap! (map-get? user-profiles tx-sender) err-insufficient-funds))
          (elapsed-blocks (- stacks-block-height (get start-block stake)))
          (reward (if (>= elapsed-blocks (get duration-blocks stake))
                      (/ (* (get amount stake) staking-reward-rate) u100)
                      u0))
          (new-rewards (- reward (get claimed-rewards stake))))
        (asserts! (> new-rewards u0) err-insufficient-funds)
        (map-set user-profiles tx-sender (merge user-profile { total-carbon-credits: (+ (get total-carbon-credits user-profile) new-rewards) }))
        (map-set staking-records tx-sender (merge stake { claimed-rewards: reward }))
        (ok new-rewards)
    )
)

(define-public (burn-carbon-credits (amount uint))
    (let ((user-profile (unwrap! (map-get? user-profiles tx-sender) err-insufficient-funds)))
        (asserts! (>= (get total-carbon-credits user-profile) amount) err-insufficient-funds)
        (map-set user-profiles tx-sender (merge user-profile { total-carbon-credits: (- (get total-carbon-credits user-profile) amount) }))
        (var-set total-carbon-credits (- (var-get total-carbon-credits) amount))
        (ok true)
    )
)

(define-read-only (get-action (action-id uint))
    (map-get? eco-actions action-id)
)

(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles user)
)

(define-read-only (get-action-type-info (action-type (string-ascii 20)))
    (map-get? action-types action-type)
)

(define-read-only (get-total-actions)
    (var-get total-actions)
)

(define-read-only (get-total-carbon-credits)
    (var-get total-carbon-credits)
)

(define-read-only (is-verifier (user principal))
    (default-to false (map-get? verifier-status user))
)

(define-read-only (calculate-reputation
        (total-user-actions uint)
        (verified-actions uint)
    )
    (if (is-eq total-user-actions u0)
        u0
        (/ (* verified-actions u100) total-user-actions)
    )
)

(define-read-only (get-staking-record (user principal))
    (map-get? staking-records user)
)

(define-read-only (get-leaderboard-score (user principal))
    (let ((profile (default-to {
            total-impact-points: u0,
            total-carbon-credits: u0,
            reputation-score: u0,
            actions-count: u0,
            verified-actions: u0,
        }
            (map-get? user-profiles user)
        )))
        {
            user: user,
            total-impact-points: (get total-impact-points profile),
            reputation-score: (get reputation-score profile),
            composite-score: (+ (* (get total-impact-points profile) u2)
                (get reputation-score profile)
            ),
        }
    )
)

(define-read-only (get-marketplace-listing (listing-id uint))
    (map-get? marketplace-listings listing-id)
)

(define-read-only (get-marketplace-stats)
    {
        total-trading-volume: (var-get total-trading-volume),
        platform-fees-collected: (var-get platform-fees-collected),
        next-listing-id: (var-get next-listing-id),
    }
)

(define-read-only (is-listing-active (listing-id uint))
    (match (map-get? marketplace-listings listing-id)
        listing (and (get active listing) (<= stacks-block-height (get expires-at listing)))
        false
    )
)
