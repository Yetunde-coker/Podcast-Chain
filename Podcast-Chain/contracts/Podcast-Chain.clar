;; Podcast Chain - Dynamic Ad Insertion with Listener Targeting
;; A smart contract for managing podcast advertisements with listener targeting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-payment (err u103))
(define-constant err-invalid-duration (err u104))
(define-constant err-ad-expired (err u105))

;; Data Variables
(define-data-var next-podcast-id uint u1)
(define-data-var next-ad-id uint u1)
(define-data-var next-listener-id uint u1)
(define-data-var platform-fee-percent uint u5) ;; 5% platform fee

;; Data Maps
(define-map podcasts 
    { podcast-id: uint }
    {
        creator: principal,
        title: (string-ascii 100),
        category: (string-ascii 50),
        active: bool,
        total-listens: uint,
        revenue-earned: uint
    }
)

(define-map advertisements
    { ad-id: uint }
    {
        advertiser: principal,
        title: (string-ascii 100),
        content-hash: (string-ascii 100),
        target-category: (string-ascii 50),
        target-age-min: uint,
        target-age-max: uint,
        bid-amount: uint,
        duration-seconds: uint,
        total-budget: uint,
        spent-budget: uint,
        active: bool,
        created-at: uint
    }
)

(define-map listeners
    { listener-id: uint }
    {
        wallet: principal,
        age: uint,
        preferred-categories: (list 5 (string-ascii 50)),
        total-listens: uint,
        earnings: uint
    }
)

(define-map podcast-listens
    { podcast-id: uint, listener-id: uint }
    {
        listen-count: uint,
        last-listen: uint
    }
)

(define-map ad-impressions
    { ad-id: uint, listener-id: uint }
    {
        impression-count: uint,
        total-earned: uint
    }
)

;; Public Functions

;; Register a new podcast
(define-public (register-podcast (title (string-ascii 100)) (category (string-ascii 50)))
    (let 
        (
            (podcast-id (var-get next-podcast-id))
        )
        (map-set podcasts 
            { podcast-id: podcast-id }
            {
                creator: tx-sender,
                title: title,
                category: category,
                active: true,
                total-listens: u0,
                revenue-earned: u0
            }
        )
        (var-set next-podcast-id (+ podcast-id u1))
        (ok podcast-id)
    )
)

;; Register a new advertisement
(define-public (create-advertisement 
    (title (string-ascii 100))
    (content-hash (string-ascii 100))
    (target-category (string-ascii 50))
    (target-age-min uint)
    (target-age-max uint)
    (bid-amount uint)
    (duration-seconds uint)
    (total-budget uint))
    (let 
        (
            (ad-id (var-get next-ad-id))
        )
        (asserts! (> duration-seconds u0) err-invalid-duration)
        (asserts! (>= total-budget bid-amount) err-insufficient-payment)
        (try! (stx-transfer? total-budget tx-sender (as-contract tx-sender)))
        
        (map-set advertisements
            { ad-id: ad-id }
            {
                advertiser: tx-sender,
                title: title,
                content-hash: content-hash,
                target-category: target-category,
                target-age-min: target-age-min,
                target-age-max: target-age-max,
                bid-amount: bid-amount,
                duration-seconds: duration-seconds,
                total-budget: total-budget,
                spent-budget: u0,
                active: true,
                created-at: stacks-block-height
            }
        )
        (var-set next-ad-id (+ ad-id u1))
        (ok ad-id)
    )
)

;; Register a new listener
(define-public (register-listener 
    (age uint)
    (preferred-categories (list 5 (string-ascii 50))))
    (let 
        (
            (listener-id (var-get next-listener-id))
        )
        (map-set listeners
            { listener-id: listener-id }
            {
                wallet: tx-sender,
                age: age,
                preferred-categories: preferred-categories,
                total-listens: u0,
                earnings: u0
            }
        )
        (var-set next-listener-id (+ listener-id u1))
        (ok listener-id)
    )
)

;; Record a podcast listen and trigger ad matching
(define-public (record-listen (podcast-id uint) (listener-id uint))
    (let 
        (
            (podcast (unwrap! (map-get? podcasts { podcast-id: podcast-id }) err-not-found))
            (listener (unwrap! (map-get? listeners { listener-id: listener-id }) err-not-found))
            (current-listens (default-to { listen-count: u0, last-listen: u0 } 
                (map-get? podcast-listens { podcast-id: podcast-id, listener-id: listener-id })))
        )
        ;; Verify listener owns the wallet
        (asserts! (is-eq (get wallet listener) tx-sender) err-owner-only)
        
        ;; Update listen count
        (map-set podcast-listens
            { podcast-id: podcast-id, listener-id: listener-id }
            {
                listen-count: (+ (get listen-count current-listens) u1),
                last-listen: stacks-block-height
            }
        )
        
        ;; Update podcast stats
        (map-set podcasts
            { podcast-id: podcast-id }
            (merge podcast { total-listens: (+ (get total-listens podcast) u1) })
        )
        
        ;; Update listener stats
        (map-set listeners
            { listener-id: listener-id }
            (merge listener { total-listens: (+ (get total-listens listener) u1) })
        )
        
        ;; Find and serve targeted ad
        (try! (serve-targeted-ad podcast-id listener-id))
        
        (ok true)
    )
)

;; Serve targeted advertisement
(define-private (serve-targeted-ad (podcast-id uint) (listener-id uint))
    (let 
        (
            (podcast (unwrap! (map-get? podcasts { podcast-id: podcast-id }) err-not-found))
            (listener (unwrap! (map-get? listeners { listener-id: listener-id }) err-not-found))
            (matched-ad (find-matching-ad (get category podcast) (get age listener)))
        )
        (match matched-ad
            ad-id (process-ad-impression ad-id listener-id)
            (ok true) ;; No matching ad found
        )
    )
)

;; Find matching advertisement based on targeting criteria
(define-private (find-matching-ad (category (string-ascii 50)) (age uint))
    ;; Simplified ad matching - in practice, this would iterate through active ads
    ;; For this example, we'll return a placeholder
    (some u1)
)

;; Process ad impression and handle payments
(define-private (process-ad-impression (ad-id uint) (listener-id uint))
    (let 
        (
            (ad (unwrap! (map-get? advertisements { ad-id: ad-id }) err-not-found))
            (listener (unwrap! (map-get? listeners { listener-id: listener-id }) err-not-found))
            (current-impressions (default-to { impression-count: u0, total-earned: u0 }
                (map-get? ad-impressions { ad-id: ad-id, listener-id: listener-id })))
            (bid-amount (get bid-amount ad))
            (platform-fee (/ (* bid-amount (var-get platform-fee-percent)) u100))
            (listener-payment (- bid-amount platform-fee))
        )
        ;; Check if ad has remaining budget
        (asserts! (>= (get total-budget ad) (+ (get spent-budget ad) bid-amount)) err-insufficient-payment)
        
        ;; Update ad impression count
        (map-set ad-impressions
            { ad-id: ad-id, listener-id: listener-id }
            {
                impression-count: (+ (get impression-count current-impressions) u1),
                total-earned: (+ (get total-earned current-impressions) listener-payment)
            }
        )
        
        ;; Update ad spent budget
        (map-set advertisements
            { ad-id: ad-id }
            (merge ad { spent-budget: (+ (get spent-budget ad) bid-amount) })
        )
        
        ;; Update listener earnings
        (map-set listeners
            { listener-id: listener-id }
            (merge listener { earnings: (+ (get earnings listener) listener-payment) })
        )
        
        ;; Transfer payment to listener
        (try! (as-contract (stx-transfer? listener-payment tx-sender (get wallet listener))))
        
        (ok true)
    )
)

;; Withdraw listener earnings
(define-public (withdraw-earnings (listener-id uint))
    (let 
        (
            (listener (unwrap! (map-get? listeners { listener-id: listener-id }) err-not-found))
            (earnings (get earnings listener))
        )
        ;; Verify listener owns the wallet
        (asserts! (is-eq (get wallet listener) tx-sender) err-owner-only)
        (asserts! (> earnings u0) err-insufficient-payment)
        
        ;; Reset earnings to 0
        (map-set listeners
            { listener-id: listener-id }
            (merge listener { earnings: u0 })
        )
        
        ;; Transfer earnings to listener
        (try! (as-contract (stx-transfer? earnings tx-sender tx-sender)))
        
        (ok earnings)
    )
)

;; Admin function to update platform fee
(define-public (set-platform-fee (new-fee-percent uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set platform-fee-percent new-fee-percent)
        (ok true)
    )
)

;; Read-only functions

;; Get podcast details
(define-read-only (get-podcast (podcast-id uint))
    (map-get? podcasts { podcast-id: podcast-id })
)

;; Get advertisement details
(define-read-only (get-advertisement (ad-id uint))
    (map-get? advertisements { ad-id: ad-id })
)

;; Get listener details
(define-read-only (get-listener (listener-id uint))
    (map-get? listeners { listener-id: listener-id })
)

;; Get listener's podcast listen history
(define-read-only (get-listen-history (podcast-id uint) (listener-id uint))
    (map-get? podcast-listens { podcast-id: podcast-id, listener-id: listener-id })
)

;; Get ad impression data
(define-read-only (get-ad-impressions (ad-id uint) (listener-id uint))
    (map-get? ad-impressions { ad-id: ad-id, listener-id: listener-id })
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
    (var-get platform-fee-percent)
)

;; Get next available IDs
(define-read-only (get-next-ids)
    {
        podcast-id: (var-get next-podcast-id),
        ad-id: (var-get next-ad-id),
        listener-id: (var-get next-listener-id)
    }
)