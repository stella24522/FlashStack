;; FlashStack - Flash Loan Protocol for Stacks
;; A decentralized flash loan protocol enabling atomic borrowing and repayment

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-liquidity (err u101))
(define-constant err-loan-not-repaid (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-loan-in-progress (err u104))
(define-constant err-callback-failed (err u105))
(define-constant err-fee-calculation-failed (err u106))

;; Flash loan fee: 0.09% (9 basis points)
(define-constant flash-loan-fee-bps u9)
(define-constant bps-denominator u10000)

;; Data Variables
(define-data-var total-liquidity uint u0)
(define-data-var total-fees-collected uint u0)
(define-data-var loan-active bool false)
(define-data-var current-loan-amount uint u0)
(define-data-var protocol-paused bool false)

;; Data Maps
(define-map liquidity-providers principal uint)
(define-map provider-rewards principal uint)

;; Read-only functions
(define-read-only (get-total-liquidity)
    (var-get total-liquidity)
)

(define-read-only (get-available-liquidity)
    (var-get total-liquidity)
)

(define-read-only (get-provider-balance (provider principal))
    (default-to u0 (map-get? liquidity-providers provider))
)

(define-read-only (get-provider-rewards (provider principal))
    (default-to u0 (map-get? provider-rewards provider))
)

(define-read-only (calculate-flash-loan-fee (amount uint))
    (ok (/ (* amount flash-loan-fee-bps) bps-denominator))
)

(define-read-only (get-total-fees-collected)
    (var-get total-fees-collected)
)

(define-read-only (is-loan-active)
    (var-get loan-active)
)

(define-read-only (is-protocol-paused)
    (var-get protocol-paused)
)

;; Public functions

;; Add liquidity to the pool
(define-public (add-liquidity (amount uint))
    (let
        (
            (current-balance (get-provider-balance tx-sender))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (not (var-get protocol-paused)) (err u107))
        
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        (map-set liquidity-providers tx-sender (+ current-balance amount))
        (var-set total-liquidity (+ (var-get total-liquidity) amount))
        
        (ok amount)
    )
)

;; Remove liquidity from the pool
(define-public (remove-liquidity (amount uint))
    (let
        (
            (current-balance (get-provider-balance tx-sender))
            (rewards (get-provider-rewards tx-sender))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= current-balance amount) err-insufficient-liquidity)
        (asserts! (not (var-get loan-active)) err-loan-in-progress)
        
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        
        (map-set liquidity-providers tx-sender (- current-balance amount))
        (var-set total-liquidity (- (var-get total-liquidity) amount))
        
        (ok amount)
    )
)

;; Claim accumulated rewards
(define-public (claim-rewards)
    (let
        (
            (rewards (get-provider-rewards tx-sender))
        )
        (asserts! (> rewards u0) err-invalid-amount)
        
        (try! (as-contract (stx-transfer? rewards tx-sender tx-sender)))
        
        (map-set provider-rewards tx-sender u0)
        
        (ok rewards)
    )
)

;; Execute flash loan
(define-public (execute-flash-loan 
    (amount uint)
    (borrower-contract principal)
)
    (let
        (
            (fee (unwrap! (calculate-flash-loan-fee amount) err-fee-calculation-failed))
            (contract-balance (var-get total-liquidity))
            (total-repayment (+ amount fee))
        )
        ;; Validations
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (not (var-get loan-active)) err-loan-in-progress)
        (asserts! (not (var-get protocol-paused)) (err u107))
        (asserts! (>= contract-balance amount) err-insufficient-liquidity)
        
        ;; Set loan as active
        (var-set loan-active true)
        (var-set current-loan-amount amount)
        
        ;; Transfer loan amount to borrower
        (try! (as-contract (stx-transfer? amount tx-sender borrower-contract)))
        
        ;; Execute borrower's callback (borrower must implement execute-operation)
        ;; Note: In production, you'd use contract-call? to the borrower's contract
        ;; For this example, we assume the borrower will repay in the same block
        
        ;; Verify repayment
        (let
            (
                (balance-after (stx-get-balance (as-contract tx-sender)))
            )
            (asserts! (>= balance-after (+ contract-balance fee)) err-loan-not-repaid)
            
            ;; Distribute fees to liquidity providers proportionally
            (var-set total-fees-collected (+ (var-get total-fees-collected) fee))
            (distribute-fees fee)
            
            ;; Reset loan state
            (var-set loan-active false)
            (var-set current-loan-amount u0)
            
            (ok {amount: amount, fee: fee, total-repayment: total-repayment})
        )
    )
)

;; Private functions

;; Distribute fees proportionally to liquidity providers
(define-private (distribute-fees (fee-amount uint))
    (begin
        ;; Simple implementation: add to total liquidity
        ;; In production, you'd iterate through providers proportionally
        (var-set total-liquidity (+ (var-get total-liquidity) fee-amount))
        true
    )
)

;; Admin functions

(define-public (pause-protocol)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-paused true)
        (ok true)
    )
)

(define-public (unpause-protocol)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-paused false)
        (ok true)
    )
)

;; Emergency withdraw (owner only)
(define-public (emergency-withdraw (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (var-get loan-active)) err-loan-in-progress)
        (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
        (ok amount)
    )
)