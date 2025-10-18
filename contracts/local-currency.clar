;; Local Currency Contract
;; Manages community-specific digital currency with velocity-based rewards,
;; local multiplier effects, and anti-speculation mechanisms

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u1000))
(define-constant ERR_INSUFFICIENT_BALANCE (err u1001))
(define-constant ERR_INVALID_AMOUNT (err u1002))
(define-constant ERR_CONVERSION_FAILED (err u1003))
(define-constant ERR_VELOCITY_TOO_LOW (err u1004))
(define-constant ERR_HOLDING_PENALTY (err u1005))
(define-constant MIN_VELOCITY_THRESHOLD u10)
(define-constant MAX_HOLDING_DAYS u30)
(define-constant VELOCITY_BONUS_RATE u5)
(define-constant LOCAL_MULTIPLIER_RATE u15)
(define-constant CONVERSION_FEE_RATE u2)

;; Data Variables
(define-data-var total-supply uint u0)
(define-data-var conversion-rate uint u100) ;; 1 local = 1.00 national currency
(define-data-var community-name (string-ascii 50) "Local Community")
(define-data-var treasury-address (optional principal) none)

;; Data Maps
(define-map balances principal uint)
(define-map last-activity principal uint)
(define-map velocity-scores principal uint)
(define-map local-business-status principal bool)
(define-map conversion-history principal {total-converted: uint, last-conversion: uint})
(define-map penalty-exempt principal bool)

;; Token metadata
(define-fungible-token local-currency)

;; Public Functions

;; Initialize contract with community settings
(define-public (initialize (community (string-ascii 50)) (treasury principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set community-name community)
    (var-set treasury-address (some treasury))
    (ok true)
  )
)

;; Mint new local currency (only treasury can mint)
(define-public (mint (recipient principal) (amount uint))
  (let ((treasury (unwrap! (var-get treasury-address) ERR_UNAUTHORIZED)))
    (asserts! (is-eq tx-sender treasury) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (ft-mint? local-currency amount recipient))
    (var-set total-supply (+ (var-get total-supply) amount))
    (update-activity recipient)
    (ok amount)
  )
)

;; Transfer currency with velocity tracking
(define-public (transfer (recipient principal) (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (check-holding-penalty tx-sender))
    (let ((sender-balance (ft-get-balance local-currency tx-sender)))
      (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
      (try! (ft-transfer? local-currency amount tx-sender recipient))
      (update-velocity-score tx-sender amount)
      (update-activity tx-sender)
      (update-activity recipient)
      (try! (apply-local-multiplier tx-sender recipient amount))
      (ok amount)
    )
  )
)

;; Convert local currency to national currency
(define-public (convert-to-national (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (check-velocity-threshold tx-sender))
    (let (
      (sender-balance (ft-get-balance local-currency tx-sender))
      (conversion-fee (/ (* amount CONVERSION_FEE_RATE) u100))
      (net-amount (- amount conversion-fee))
      (national-amount (/ (* net-amount (var-get conversion-rate)) u100))
    )
      (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
      (try! (ft-burn? local-currency amount tx-sender))
      (update-conversion-history tx-sender amount)
      (var-set total-supply (- (var-get total-supply) amount))
      (ok national-amount)
    )
  )
)

;; Register as local business
(define-public (register-local-business)
  (begin
    (map-set local-business-status tx-sender true)
    (map-set penalty-exempt tx-sender true)
    (ok true)
  )
)

;; Claim velocity rewards
(define-public (claim-velocity-rewards)
  (let (
    (velocity (default-to u0 (map-get? velocity-scores tx-sender)))
    (reward-amount (/ (* velocity VELOCITY_BONUS_RATE) u100))
  )
    (asserts! (> velocity MIN_VELOCITY_THRESHOLD) ERR_VELOCITY_TOO_LOW)
    (try! (ft-mint? local-currency reward-amount tx-sender))
    (var-set total-supply (+ (var-get total-supply) reward-amount))
    (map-set velocity-scores tx-sender u0) ;; Reset after claiming
    (update-activity tx-sender)
    (ok reward-amount)
  )
)

;; Update conversion rate (treasury only)
(define-public (update-conversion-rate (new-rate uint))
  (let ((treasury (unwrap! (var-get treasury-address) ERR_UNAUTHORIZED)))
    (asserts! (is-eq tx-sender treasury) ERR_UNAUTHORIZED)
    (asserts! (> new-rate u0) ERR_INVALID_AMOUNT)
    (var-set conversion-rate new-rate)
    (ok new-rate)
  )
)

;; Emergency burn function (treasury only)
(define-public (emergency-burn (amount uint))
  (let ((treasury (unwrap! (var-get treasury-address) ERR_UNAUTHORIZED)))
    (asserts! (is-eq tx-sender treasury) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (let ((treasury-balance (ft-get-balance local-currency treasury)))
      (asserts! (>= treasury-balance amount) ERR_INSUFFICIENT_BALANCE)
      (try! (ft-burn? local-currency amount treasury))
      (var-set total-supply (- (var-get total-supply) amount))
      (ok amount)
    )
  )
)

;; Read-Only Functions

;; Get balance
(define-read-only (get-balance (account principal))
  (ft-get-balance local-currency account)
)

;; Get total supply
(define-read-only (get-total-supply)
  (var-get total-supply)
)

;; Get velocity score
(define-read-only (get-velocity-score (account principal))
  (default-to u0 (map-get? velocity-scores account))
)

;; Get local business status
(define-read-only (is-local-business (account principal))
  (default-to false (map-get? local-business-status account))
)

;; Get conversion rate
(define-read-only (get-conversion-rate)
  (var-get conversion-rate)
)

;; Calculate holding penalty
(define-read-only (calculate-holding-penalty (account principal))
  (let (
    (last-active (default-to stacks-block-height (map-get? last-activity account)))
    (days-inactive (/ (- stacks-block-height last-active) u144)) ;; Assuming 144 blocks per day
    (balance (ft-get-balance local-currency account))
  )
    (if (and (> days-inactive MAX_HOLDING_DAYS) (> balance u0))
      (/ (* balance days-inactive) u1000) ;; 0.1% per day penalty
      u0
    )
  )
)

;; Get community name
(define-read-only (get-community-name)
  (var-get community-name)
)

;; Get treasury address
(define-read-only (get-treasury-address)
  (var-get treasury-address)
)

;; Private Functions

;; Update last activity timestamp
(define-private (update-activity (account principal))
  (begin
    (map-set last-activity account stacks-block-height)
    true
  )
)

;; Update velocity score based on transaction amount
(define-private (update-velocity-score (account principal) (amount uint))
  (let (
    (current-score (default-to u0 (map-get? velocity-scores account)))
    (new-score (+ current-score (/ amount u10))) ;; Velocity increases with transaction size
  )
    (map-set velocity-scores account new-score)
    true
  )
)

;; Apply local business multiplier
(define-private (apply-local-multiplier (sender principal) (recipient principal) (amount uint))
  (if (is-local-business recipient)
    (let (
      (bonus-amount (/ (* amount LOCAL_MULTIPLIER_RATE) u100))
      (treasury (unwrap-panic (var-get treasury-address)))
    )
      ;; Mint bonus tokens for local business transactions
      (try! (ft-mint? local-currency bonus-amount recipient))
      (var-set total-supply (+ (var-get total-supply) bonus-amount))
      (ok true)
    )
    (ok true)
  )
)

;; Check velocity threshold for conversions
(define-private (check-velocity-threshold (account principal))
  (let ((velocity (default-to u0 (map-get? velocity-scores account))))
    (if (>= velocity MIN_VELOCITY_THRESHOLD)
      (ok true)
      ERR_VELOCITY_TOO_LOW
    )
  )
)

;; Check and apply holding penalty
(define-private (check-holding-penalty (account principal))
  (if (default-to false (map-get? penalty-exempt account))
    (ok true)
    (let ((penalty (calculate-holding-penalty account)))
      (if (> penalty u0)
        (begin
          (try! (ft-burn? local-currency penalty account))
          (var-set total-supply (- (var-get total-supply) penalty))
          (update-activity account)
          (ok true)
        )
        (ok true)
      )
    )
  )
)

;; Update conversion history
(define-private (update-conversion-history (account principal) (amount uint))
  (let (
    (current-history (default-to {total-converted: u0, last-conversion: u0} 
                     (map-get? conversion-history account)))
    (new-total (+ (get total-converted current-history) amount))
  )
    (map-set conversion-history account {
      total-converted: new-total,
      last-conversion: stacks-block-height
    })
    true
  )
)

