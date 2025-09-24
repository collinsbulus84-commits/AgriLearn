;; AgriLearn Training Rewards Contract
;; Token-based rewards for farmer training and education

;; Error constants
(define-constant ERR-NOT-AUTHORIZED u100)
(define-constant ERR-INVALID-AMOUNT u101)
(define-constant ERR-FARMER-NOT-FOUND u102)
(define-constant ERR-INVALID-SKILL-LEVEL u103)
(define-constant ERR-INSUFFICIENT-TOKENS u104)
(define-constant ERR-WORKSHOP-NOT-FOUND u105)
(define-constant ERR-ALREADY-COMPLETED u106)
(define-constant ERR-INVALID-INSTRUCTOR u107)
(define-constant ERR-INVALID-CATEGORY u108)
(define-constant ERR-STREAK-BROKEN u109)
(define-constant ERR-REFERRAL-EXISTS u110)

;; Token reward constants
(define-constant WORKSHOP-ATTENDANCE-TOKENS u10)
(define-constant SKILL-CERTIFICATION-TOKENS u25)
(define-constant ADVANCED-TRAINING-TOKENS u50)
(define-constant COMMUNITY-LEADERSHIP-TOKENS u100)
(define-constant REFERRAL-BONUS-TOKENS u5)
(define-constant STREAK-BONUS-TOKENS u3)

;; Skill level constants
(define-constant SKILL-BEGINNER u0)
(define-constant SKILL-INTERMEDIATE u1)
(define-constant SKILL-ADVANCED u2)
(define-constant SKILL-EXPERT u3)

;; Training category constants
(define-constant CATEGORY-CROP-PRODUCTION u0)
(define-constant CATEGORY-LIVESTOCK u1)
(define-constant CATEGORY-SUSTAINABLE-AGRICULTURE u2)
(define-constant CATEGORY-FARM-BUSINESS u3)
(define-constant CATEGORY-TECHNOLOGY u4)

;; Data variables
(define-data-var platform-owner principal tx-sender)
(define-data-var total-tokens-distributed uint u0)
(define-data-var total-farmers-registered uint u0)
(define-data-var total-workshops-completed uint u0)
(define-data-var token-supply uint u1000000) ;; 1M tokens initial supply
(define-data-var tokens-in-circulation uint u0)

;; Farmer profile structure
(define-map farmer-profiles principal {
    name: (string-ascii 100),
    location: (string-ascii 100),
    farm-size: uint,
    primary-crops: (list 5 (string-ascii 30)),
    total-tokens: uint,
    workshops-completed: uint,
    skill-level: uint,
    certification-count: uint,
    joined-at: uint,
    last-activity: uint,
    streak-count: uint,
    referrals-made: uint,
    is-verified: bool
})

;; Token balance tracking
(define-map token-balances principal uint)

;; Workshop completion tracking
(define-map workshop-completions { farmer: principal, workshop-id: uint } {
    completed-at: uint,
    tokens-earned: uint,
    feedback-score: uint,
    certificate-issued: bool
})

;; Skill certifications
(define-map skill-certifications { farmer: principal, category: uint, level: uint } {
    certified-at: uint,
    certifying-instructor: principal,
    tokens-earned: uint,
    valid-until: uint
})

;; Farmer learning history
(define-map learning-history principal {
    total-hours: uint,
    categories-completed: (list 10 uint),
    achievements: (list 20 (string-ascii 50)),
    mentor-activities: uint,
    peer-reviews-given: uint,
    peer-reviews-received: uint
})

;; Token staking for long-term benefits
(define-map token-stakes principal {
    staked-amount: uint,
    staked-at: uint,
    stake-duration: uint,
    rewards-earned: uint
})

;; Referral tracking
(define-map referrals { referrer: principal, referee: principal } {
    referred-at: uint,
    bonus-earned: uint,
    referee-active: bool
})

;; Token redemption options
(define-map redemption-options uint {
    item-name: (string-ascii 100),
    description: (string-ascii 200),
    token-cost: uint,
    category: (string-ascii 50),
    available-quantity: uint,
    is-active: bool
})

;; Farmer achievements and badges
(define-map farmer-achievements principal {
    workshop-badges: (list 10 (string-ascii 50)),
    skill-badges: (list 10 (string-ascii 50)),
    leadership-badges: (list 5 (string-ascii 50)),
    special-recognitions: (list 5 (string-ascii 100))
})

;; Read-only functions
(define-read-only (get-farmer-profile (farmer principal))
    (map-get? farmer-profiles farmer)
)

(define-read-only (get-token-balance (farmer principal))
    (default-to u0 (map-get? token-balances farmer))
)

(define-read-only (get-workshop-completion (farmer principal) (workshop-id uint))
    (map-get? workshop-completions { farmer: farmer, workshop-id: workshop-id })
)

(define-read-only (get-skill-certification (farmer principal) (category uint) (level uint))
    (map-get? skill-certifications { farmer: farmer, category: category, level: level })
)

(define-read-only (get-learning-history (farmer principal))
    (map-get? learning-history farmer)
)

(define-read-only (get-token-stake (farmer principal))
    (map-get? token-stakes farmer)
)

(define-read-only (get-platform-stats)
    {
        total-tokens-distributed: (var-get total-tokens-distributed),
        total-farmers: (var-get total-farmers-registered),
        total-workshops-completed: (var-get total-workshops-completed),
        tokens-in-circulation: (var-get tokens-in-circulation),
        platform-owner: (var-get platform-owner)
    }
)

(define-read-only (calculate-streak-bonus (streak-count uint))
    (if (<= streak-count u5)
        u0
        (if (<= streak-count u10)
            STREAK-BONUS-TOKENS
            (* STREAK-BONUS-TOKENS u2)
        )
    )
)

;; Private helper functions
(define-private (update-farmer-activity (farmer principal))
    (let 
        (
            (current-profile (unwrap! (map-get? farmer-profiles farmer) (err ERR-FARMER-NOT-FOUND)))
        )
        (map-set farmer-profiles farmer
            (merge current-profile {
                last-activity: stacks-block-height,
                workshops-completed: (+ (get workshops-completed current-profile) u1)
            })
        )
        (ok true)
    )
)

(define-private (mint-tokens (farmer principal) (amount uint))
    (let 
        (
            (current-balance (get-token-balance farmer))
            (new-balance (+ current-balance amount))
        )
        (map-set token-balances farmer new-balance)
        (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) amount))
        (var-set tokens-in-circulation (+ (var-get tokens-in-circulation) amount))
        (ok new-balance)
    )
)

;; Public functions

;; Register as a farmer
(define-public (register-farmer 
    (name (string-ascii 100))
    (location (string-ascii 100))
    (farm-size uint)
    (primary-crops (list 5 (string-ascii 30)))
)
    (let 
        (
            (farmer-id tx-sender)
        )
        (asserts! (is-none (map-get? farmer-profiles farmer-id)) (err ERR-ALREADY-COMPLETED))
        
        ;; Create farmer profile
        (map-set farmer-profiles farmer-id {
            name: name,
            location: location,
            farm-size: farm-size,
            primary-crops: primary-crops,
            total-tokens: u0,
            workshops-completed: u0,
            skill-level: SKILL-BEGINNER,
            certification-count: u0,
            joined-at: stacks-block-height,
            last-activity: stacks-block-height,
            streak-count: u0,
            referrals-made: u0,
            is-verified: false
        })
        
        ;; Initialize learning history
        (map-set learning-history farmer-id {
            total-hours: u0,
            categories-completed: (list),
            achievements: (list),
            mentor-activities: u0,
            peer-reviews-given: u0,
            peer-reviews-received: u0
        })
        
        ;; Initialize token balance
        (map-set token-balances farmer-id u0)
        
        ;; Update platform stats
        (var-set total-farmers-registered (+ (var-get total-farmers-registered) u1))
        
        (ok farmer-id)
    )
)

;; Complete workshop and earn tokens
(define-public (complete-workshop 
    (workshop-id uint)
    (feedback-score uint)
    (duration-hours uint)
)
    (let 
        (
            (farmer tx-sender)
            (farmer-profile (unwrap! (map-get? farmer-profiles farmer) (err ERR-FARMER-NOT-FOUND)))
            (base-tokens WORKSHOP-ATTENDANCE-TOKENS)
            (streak-bonus (calculate-streak-bonus (get streak-count farmer-profile)))
            (total-tokens (+ base-tokens streak-bonus))
        )
        ;; Check if workshop already completed
        (asserts! (is-none (map-get? workshop-completions { farmer: farmer, workshop-id: workshop-id })) (err ERR-ALREADY-COMPLETED))
        
        ;; Record workshop completion
        (map-set workshop-completions { farmer: farmer, workshop-id: workshop-id } {
            completed-at: stacks-block-height,
            tokens-earned: total-tokens,
            feedback-score: feedback-score,
            certificate-issued: true
        })
        
        ;; Update learning history
        (let 
            (
                (current-history (default-to 
                    { total-hours: u0, categories-completed: (list), achievements: (list),
                      mentor-activities: u0, peer-reviews-given: u0, peer-reviews-received: u0 }
                    (map-get? learning-history farmer)
                ))
            )
            (map-set learning-history farmer
                (merge current-history {
                    total-hours: (+ (get total-hours current-history) duration-hours)
                })
            )
        )
        
        ;; Mint and distribute tokens
        (unwrap! (mint-tokens farmer total-tokens) (err ERR-INVALID-AMOUNT))
        
        ;; Update farmer profile
        (map-set farmer-profiles farmer
            (merge farmer-profile {
                total-tokens: (+ (get total-tokens farmer-profile) total-tokens),
                streak-count: (+ (get streak-count farmer-profile) u1),
                last-activity: stacks-block-height
            })
        )
        
        ;; Update platform stats
        (var-set total-workshops-completed (+ (var-get total-workshops-completed) u1))
        
        (ok total-tokens)
    )
)

;; Earn skill certification
(define-public (earn-certification 
    (category uint)
    (level uint)
    (certifying-instructor principal)
    (valid-duration uint)
)
    (let 
        (
            (farmer tx-sender)
            (farmer-profile (unwrap! (map-get? farmer-profiles farmer) (err ERR-FARMER-NOT-FOUND)))
            (certification-tokens SKILL-CERTIFICATION-TOKENS)
        )
        ;; Validate skill level progression
        (asserts! (<= level SKILL-EXPERT) (err ERR-INVALID-SKILL-LEVEL))
        (asserts! (<= category CATEGORY-TECHNOLOGY) (err ERR-INVALID-CATEGORY))
        
        ;; Check if certification already exists
        (asserts! (is-none (map-get? skill-certifications { farmer: farmer, category: category, level: level })) (err ERR-ALREADY-COMPLETED))
        
        ;; Record certification
        (map-set skill-certifications { farmer: farmer, category: category, level: level } {
            certified-at: stacks-block-height,
            certifying-instructor: certifying-instructor,
            tokens-earned: certification-tokens,
            valid-until: (+ stacks-block-height valid-duration)
        })
        
        ;; Mint tokens
        (unwrap! (mint-tokens farmer certification-tokens) (err ERR-INVALID-AMOUNT))
        
        ;; Update farmer profile
        (map-set farmer-profiles farmer
            (merge farmer-profile {
                skill-level: (if (> level (get skill-level farmer-profile)) level (get skill-level farmer-profile)),
                certification-count: (+ (get certification-count farmer-profile) u1),
                total-tokens: (+ (get total-tokens farmer-profile) certification-tokens)
            })
        )
        
        (ok certification-tokens)
    )
)

;; Refer new farmer
(define-public (refer-farmer (referee principal))
    (let 
        (
            (referrer tx-sender)
            (referrer-profile (unwrap! (map-get? farmer-profiles referrer) (err ERR-FARMER-NOT-FOUND)))
        )
        ;; Check if referral already exists
        (asserts! (is-none (map-get? referrals { referrer: referrer, referee: referee })) (err ERR-REFERRAL-EXISTS))
        
        ;; Verify referee is registered
        (asserts! (is-some (map-get? farmer-profiles referee)) (err ERR-FARMER-NOT-FOUND))
        
        ;; Record referral
        (map-set referrals { referrer: referrer, referee: referee } {
            referred-at: stacks-block-height,
            bonus-earned: REFERRAL-BONUS-TOKENS,
            referee-active: true
        })
        
        ;; Award referral bonus
        (unwrap! (mint-tokens referrer REFERRAL-BONUS-TOKENS) (err ERR-INVALID-AMOUNT))
        
        ;; Update referrer profile
        (map-set farmer-profiles referrer
            (merge referrer-profile {
                referrals-made: (+ (get referrals-made referrer-profile) u1),
                total-tokens: (+ (get total-tokens referrer-profile) REFERRAL-BONUS-TOKENS)
            })
        )
        
        (ok REFERRAL-BONUS-TOKENS)
    )
)

;; Stake tokens for long-term benefits
(define-public (stake-tokens (amount uint) (duration uint))
    (let 
        (
            (farmer tx-sender)
            (current-balance (get-token-balance farmer))
            (existing-stake (map-get? token-stakes farmer))
        )
        (asserts! (>= current-balance amount) (err ERR-INSUFFICIENT-TOKENS))
        (asserts! (is-none existing-stake) (err ERR-ALREADY-COMPLETED))
        
        ;; Create stake
        (map-set token-stakes farmer {
            staked-amount: amount,
            staked-at: stacks-block-height,
            stake-duration: duration,
            rewards-earned: u0
        })
        
        ;; Reduce circulating balance
        (map-set token-balances farmer (- current-balance amount))
        (var-set tokens-in-circulation (- (var-get tokens-in-circulation) amount))
        
        (ok true)
    )
)

;; Redeem tokens for farming supplies
(define-public (redeem-tokens (redemption-id uint) (quantity uint))
    (let 
        (
            (farmer tx-sender)
            (current-balance (get-token-balance farmer))
            (redemption-option (unwrap! (map-get? redemption-options redemption-id) (err ERR-WORKSHOP-NOT-FOUND)))
            (total-cost (* (get token-cost redemption-option) quantity))
        )
        (asserts! (>= current-balance total-cost) (err ERR-INSUFFICIENT-TOKENS))
        (asserts! (get is-active redemption-option) (err ERR-INVALID-AMOUNT))
        (asserts! (>= (get available-quantity redemption-option) quantity) (err ERR-INSUFFICIENT-TOKENS))
        
        ;; Deduct tokens
        (map-set token-balances farmer (- current-balance total-cost))
        (var-set tokens-in-circulation (- (var-get tokens-in-circulation) total-cost))
        
        ;; Update redemption option availability
        (map-set redemption-options redemption-id
            (merge redemption-option {
                available-quantity: (- (get available-quantity redemption-option) quantity)
            })
        )
        
        (ok total-cost)
    )
)

;; title: training-rewards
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

