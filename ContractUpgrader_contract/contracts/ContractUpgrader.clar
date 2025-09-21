
;; title: ContractUpgrader
;; version: 1.0.0
;; summary: Address reputation system for smart contract upgrade manager safety and competence scoring
;; description: This contract maintains reputation scores for addresses that manage smart contract upgrades,
;;              tracking their safety record, competence level, and upgrade history to help assess risk.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_MANAGER_NOT_FOUND (err u101))
(define-constant ERR_INVALID_SCORE (err u102))
(define-constant ERR_MANAGER_ALREADY_EXISTS (err u103))
(define-constant ERR_INVALID_UPGRADE_TYPE (err u104))

(define-constant CONTRACT_OWNER tx-sender)
(define-constant MAX_REPUTATION_SCORE u1000)
(define-constant MIN_REPUTATION_SCORE u0)
(define-constant INITIAL_REPUTATION_SCORE u500)

;; Upgrade outcome types
(define-constant UPGRADE_SUCCESS u1)
(define-constant UPGRADE_FAILURE u2)
(define-constant UPGRADE_ROLLBACK u3)

;; data vars
(define-data-var contract-admin principal CONTRACT_OWNER)

;; data maps

;; Map to store upgrade manager profiles
(define-map upgrade-managers
    principal
    {
        reputation-score: uint,
        total-upgrades: uint,
        successful-upgrades: uint,
        failed-upgrades: uint,
        rollbacks: uint,
        registration-block: uint,
        last-activity-block: uint,
        is-active: bool
    }
)

;; Map to store individual upgrade records
(define-map upgrade-history
    {manager: principal, upgrade-id: uint}
    {
        target-contract: principal,
        upgrade-type: uint,
        outcome: uint,
        block-height: uint,
        gas-used: uint,
        severity-impact: uint  ;; 1-10 scale
    }
)

;; Map to track upgrade IDs per manager
(define-map manager-upgrade-counter
    principal
    uint
)

;; Map to store competence endorsements from other managers
(define-map endorsements
    {endorser: principal, endorsed: principal}
    {
        endorsement-score: uint,
        block-height: uint
    }
)

;; public functions

;; Register a new upgrade manager
(define-public (register-manager)
    (let
        (
            (manager tx-sender)
            (current-block block-height)
        )
        (asserts! (is-none (map-get? upgrade-managers manager)) ERR_MANAGER_ALREADY_EXISTS)

        (map-set upgrade-managers manager {
            reputation-score: INITIAL_REPUTATION_SCORE,
            total-upgrades: u0,
            successful-upgrades: u0,
            failed-upgrades: u0,
            rollbacks: u0,
            registration-block: current-block,
            last-activity-block: current-block,
            is-active: true
        })

        (map-set manager-upgrade-counter manager u0)
        (ok true)
    )
)

;; Record an upgrade attempt and its outcome
(define-public (record-upgrade (target-contract principal) (upgrade-type uint) (outcome uint) (gas-used uint) (severity-impact uint))
    (let
        (
            (manager tx-sender)
            (manager-data (unwrap! (map-get? upgrade-managers manager) ERR_MANAGER_NOT_FOUND))
            (current-upgrade-id (default-to u0 (map-get? manager-upgrade-counter manager)))
            (new-upgrade-id (+ current-upgrade-id u1))
        )
        ;; Validate inputs
        (asserts! (or (is-eq outcome UPGRADE_SUCCESS) (is-eq outcome UPGRADE_FAILURE) (is-eq outcome UPGRADE_ROLLBACK)) ERR_INVALID_UPGRADE_TYPE)
        (asserts! (<= severity-impact u10) ERR_INVALID_SCORE)
        (asserts! (>= severity-impact u1) ERR_INVALID_SCORE)

        ;; Record the upgrade
        (map-set upgrade-history
            {manager: manager, upgrade-id: new-upgrade-id}
            {
                target-contract: target-contract,
                upgrade-type: upgrade-type,
                outcome: outcome,
                block-height: block-height,
                gas-used: gas-used,
                severity-impact: severity-impact
            }
        )

        ;; Update manager statistics and reputation
        (let
            (
                (new-total (+ (get total-upgrades manager-data) u1))
                (new-successful (if (is-eq outcome UPGRADE_SUCCESS) (+ (get successful-upgrades manager-data) u1) (get successful-upgrades manager-data)))
                (new-failed (if (is-eq outcome UPGRADE_FAILURE) (+ (get failed-upgrades manager-data) u1) (get failed-upgrades manager-data)))
                (new-rollbacks (if (is-eq outcome UPGRADE_ROLLBACK) (+ (get rollbacks manager-data) u1) (get rollbacks manager-data)))
                (new-reputation (calculate-reputation-score new-total new-successful new-failed new-rollbacks severity-impact outcome))
            )

            (map-set upgrade-managers manager {
                reputation-score: new-reputation,
                total-upgrades: new-total,
                successful-upgrades: new-successful,
                failed-upgrades: new-failed,
                rollbacks: new-rollbacks,
                registration-block: (get registration-block manager-data),
                last-activity-block: block-height,
                is-active: true
            })

            (map-set manager-upgrade-counter manager new-upgrade-id)
            (ok new-reputation)
        )
    )
)

;; Endorse another manager's competence
(define-public (endorse-manager (endorsed principal) (endorsement-score uint))
    (let
        (
            (endorser tx-sender)
            (endorser-data (unwrap! (map-get? upgrade-managers endorser) ERR_MANAGER_NOT_FOUND))
            (endorsed-data (unwrap! (map-get? upgrade-managers endorsed) ERR_MANAGER_NOT_FOUND))
        )
        ;; Validate endorsement score
        (asserts! (<= endorsement-score u100) ERR_INVALID_SCORE)
        (asserts! (>= endorsement-score u1) ERR_INVALID_SCORE)

        ;; Only allow endorsements from managers with good reputation
        (asserts! (>= (get reputation-score endorser-data) u600) ERR_UNAUTHORIZED)

        ;; Record the endorsement
        (map-set endorsements
            {endorser: endorser, endorsed: endorsed}
            {
                endorsement-score: endorsement-score,
                block-height: block-height
            }
        )
        (ok true)
    )
)

;; Deactivate a manager (admin only)
(define-public (deactivate-manager (manager principal))
    (let
        (
            (manager-data (unwrap! (map-get? upgrade-managers manager) ERR_MANAGER_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)

        (map-set upgrade-managers manager (merge manager-data {is-active: false}))
        (ok true)
    )
)

;; Update contract admin (admin only)
(define-public (set-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)
        (var-set contract-admin new-admin)
        (ok true)
    )
)

;; read only functions

;; Get manager reputation data
(define-read-only (get-manager-reputation (manager principal))
    (map-get? upgrade-managers manager)
)

;; Get upgrade history for a specific upgrade
(define-read-only (get-upgrade-record (manager principal) (upgrade-id uint))
    (map-get? upgrade-history {manager: manager, upgrade-id: upgrade-id})
)

;; Get endorsement between two managers
(define-read-only (get-endorsement (endorser principal) (endorsed principal))
    (map-get? endorsements {endorser: endorser, endorsed: endorsed})
)

;; Calculate success rate for a manager
(define-read-only (get-success-rate (manager principal))
    (match (map-get? upgrade-managers manager)
        manager-data
        (let
            (
                (total (get total-upgrades manager-data))
                (successful (get successful-upgrades manager-data))
            )
            (if (> total u0)
                (some (/ (* successful u100) total))
                (some u0)
            )
        )
        none
    )
)

;; Check if manager is qualified for high-risk upgrades
(define-read-only (is-qualified-for-high-risk (manager principal))
    (match (map-get? upgrade-managers manager)
        manager-data
        (and
            (get is-active manager-data)
            (>= (get reputation-score manager-data) u750)
            (>= (get total-upgrades manager-data) u10)
        )
        false
    )
)

;; Get current admin
(define-read-only (get-admin)
    (var-get contract-admin)
)

;; private functions

;; Calculate reputation score based on upgrade history
(define-private (calculate-reputation-score (total uint) (successful uint) (failed uint) (rollbacks uint) (severity uint) (outcome uint))
    (let
        (
            (base-score INITIAL_REPUTATION_SCORE)
            (success-bonus (if (> total u0) (/ (* successful u300) total) u0))
            (failure-penalty (if (> total u0) (/ (* failed u200) total) u0))
            (rollback-penalty (if (> total u0) (/ (* rollbacks u150) total) u0))
            (severity-modifier (if (is-eq outcome UPGRADE_FAILURE) severity u1))
            (final-penalty (* (+ failure-penalty rollback-penalty) severity-modifier))
        )
        (let
            (
                (calculated-score (+ base-score success-bonus))
                (adjusted-score (if (>= calculated-score final-penalty) (- calculated-score final-penalty) u0))
            )
            (if (> adjusted-score MAX_REPUTATION_SCORE)
                MAX_REPUTATION_SCORE
                adjusted-score
            )
        )
    )
)

