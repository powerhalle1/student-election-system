;; Student Election System - Transparent On-Chain Voting
;; A decentralized voting platform for university elections

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-registered (err u103))
(define-constant err-election-closed (err u104))
(define-constant err-election-active (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-invalid-candidate (err u107))
(define-constant err-not-eligible (err u108))
(define-constant err-invalid-time (err u109))
(define-constant err-election-not-started (err u110))
(define-constant err-unauthorized (err u111))
(define-constant err-invalid-input (err u112))

;; Data Variables
(define-data-var election-counter uint u0)
(define-data-var student-counter uint u0)
(define-data-var candidate-counter uint u0)
(define-data-var total-elections-created uint u0)
(define-data-var total-votes-cast uint u0)

;; Data Maps

;; Student registration mapping
(define-map students
  { student-id: uint }
  {
    wallet: principal,
    student-number: (string-ascii 20),
    university-id: (string-ascii 50),
    registration-date: uint,
    is-verified: bool,
    vote-count: uint
  }
)

;; Reverse lookup: principal to student-id
(define-map student-wallets
  { wallet: principal }
  { student-id: uint }
)

;; Election details mapping
(define-map elections
  { election-id: uint }
  {
    name: (string-utf8 100),
    description: (string-utf8 500),
    creator: principal,
    start-block: uint,
    end-block: uint,
    is-active: bool,
    is-closed: bool,
    total-votes: uint,
    winner-candidate-id: (optional uint)
  }
)

;; Candidate mapping
(define-map candidates
  { election-id: uint, candidate-id: uint }
  {
    name: (string-utf8 100),
    description: (string-utf8 300),
    vote-count: uint,
    wallet: principal
  }
)

;; Track candidate count per election
(define-map election-candidate-count
  { election-id: uint }
  { count: uint }
)

;; Voting records: track if student voted in election
(define-map votes
  { election-id: uint, student-id: uint }
  {
    candidate-id: uint,
    vote-block: uint,
    timestamp: uint
  }
)

;; Election administrators
(define-map administrators
  { wallet: principal }
  { is-admin: bool, appointed-by: principal }
)

;; Student eligibility per election
(define-map election-eligibility
  { election-id: uint, student-id: uint }
  { is-eligible: bool }
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-administrator (wallet principal))
  (default-to false (get is-admin (map-get? administrators { wallet: wallet })))
)

(define-private (get-student-id-by-wallet (wallet principal))
  (get student-id (map-get? student-wallets { wallet: wallet }))
)

(define-private (increment-election-counter)
  (let ((current (var-get election-counter)))
    (var-set election-counter (+ current u1))
    current
  )
)

(define-private (increment-student-counter)
  (let ((current (var-get student-counter)))
    (var-set student-counter (+ current u1))
    current
  )
)

(define-private (increment-candidate-counter)
  (let ((current (var-get candidate-counter)))
    (var-set candidate-counter (+ current u1))
    current
  )
)

;; Public Functions

;; Register a new student voter
(define-public (register-student (student-number (string-ascii 20)) (university-id (string-ascii 50)))
  (let
    (
      (student-id (increment-student-counter))
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? student-wallets { wallet: caller })) err-already-registered)
    (asserts! (> (len student-number) u0) err-invalid-input)
    (asserts! (> (len university-id) u0) err-invalid-input)
    
    (map-set students
      { student-id: student-id }
      {
        wallet: caller,
        student-number: student-number,
        university-id: university-id,
        registration-date: stacks-block-height,
        is-verified: true,
        vote-count: u0
      }
    )
    (map-set student-wallets
      { wallet: caller }
      { student-id: student-id }
    )
    (ok student-id)
  )
)

;; Appoint an election administrator
(define-public (appoint-administrator (admin-wallet principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set administrators
      { wallet: admin-wallet }
      { is-admin: true, appointed-by: tx-sender }
    )
    (ok true)
  )
)

;; Create a new election
(define-public (create-election 
    (name (string-utf8 100)) 
    (description (string-utf8 500)) 
    (start-block uint) 
    (end-block uint)
  )
  (let
    (
      (election-id (increment-election-counter))
      (caller tx-sender)
    )
    (asserts! (or (is-contract-owner) (is-administrator caller)) err-unauthorized)
    (asserts! (> end-block start-block) err-invalid-time)
    (asserts! (>= start-block stacks-block-height) err-invalid-time)
    (asserts! (> (len name) u0) err-invalid-input)
    
    (map-set elections
      { election-id: election-id }
      {
        name: name,
        description: description,
        creator: caller,
        start-block: start-block,
        end-block: end-block,
        is-active: true,
        is-closed: false,
        total-votes: u0,
        winner-candidate-id: none
      }
    )
    (map-set election-candidate-count
      { election-id: election-id }
      { count: u0 }
    )
    (var-set total-elections-created (+ (var-get total-elections-created) u1))
    (ok election-id)
  )
)

;; Add a candidate to an election
(define-public (add-candidate 
    (election-id uint) 
    (name (string-utf8 100)) 
    (description (string-utf8 300))
    (candidate-wallet principal)
  )
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
      (candidate-count-data (unwrap! (map-get? election-candidate-count { election-id: election-id }) err-not-found))
      (current-count (get count candidate-count-data))
      (new-candidate-id (+ current-count u1))
    )
    (asserts! (or (is-contract-owner) (is-administrator tx-sender)) err-unauthorized)
    (asserts! (get is-active election) err-election-closed)
    (asserts! (not (get is-closed election)) err-election-closed)
    (asserts! (> (len name) u0) err-invalid-input)
    
    (map-set candidates
      { election-id: election-id, candidate-id: new-candidate-id }
      {
        name: name,
        description: description,
        vote-count: u0,
        wallet: candidate-wallet
      }
    )
    (map-set election-candidate-count
      { election-id: election-id }
      { count: new-candidate-id }
    )
    (ok new-candidate-id)
  )
)

;; Set student eligibility for an election
(define-public (set-student-eligibility (election-id uint) (student-id uint) (eligible bool))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
      (student (unwrap! (map-get? students { student-id: student-id }) err-not-found))
    )
    (asserts! (or (is-contract-owner) (is-administrator tx-sender)) err-unauthorized)
    (map-set election-eligibility
      { election-id: election-id, student-id: student-id }
      { is-eligible: eligible }
    )
    (ok true)
  )
)

;; Cast a vote
(define-public (cast-vote (election-id uint) (candidate-id uint))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
      (student-id (unwrap! (get-student-id-by-wallet tx-sender) err-not-registered))
      (student (unwrap! (map-get? students { student-id: student-id }) err-not-registered))
      (candidate (unwrap! (map-get? candidates { election-id: election-id, candidate-id: candidate-id }) err-invalid-candidate))
      (eligibility (default-to { is-eligible: true } (map-get? election-eligibility { election-id: election-id, student-id: student-id })))
    )
    ;; Validation checks
    (asserts! (get is-verified student) err-not-eligible)
    (asserts! (get is-eligible eligibility) err-not-eligible)
    (asserts! (get is-active election) err-election-closed)
    (asserts! (not (get is-closed election)) err-election-closed)
    (asserts! (>= stacks-block-height (get start-block election)) err-election-not-started)
    (asserts! (<= stacks-block-height (get end-block election)) err-election-closed)
    (asserts! (is-none (map-get? votes { election-id: election-id, student-id: student-id })) err-already-voted)
    
    ;; Record the vote
    (map-set votes
      { election-id: election-id, student-id: student-id }
      {
        candidate-id: candidate-id,
        vote-block: stacks-block-height,
        timestamp: stacks-block-height
      }
    )
    
    ;; Update candidate vote count
    (map-set candidates
      { election-id: election-id, candidate-id: candidate-id }
      (merge candidate { vote-count: (+ (get vote-count candidate) u1) })
    )
    
    ;; Update election total votes
    (map-set elections
      { election-id: election-id }
      (merge election { total-votes: (+ (get total-votes election) u1) })
    )
    
    ;; Update student vote count
    (map-set students
      { student-id: student-id }
      (merge student { vote-count: (+ (get vote-count student) u1) })
    )
    
    (var-set total-votes-cast (+ (var-get total-votes-cast) u1))
    (ok true)
  )
)

;; Close an election
(define-public (close-election (election-id uint))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
    )
    (asserts! (or (is-contract-owner) (is-administrator tx-sender)) err-unauthorized)
    (asserts! (not (get is-closed election)) err-election-closed)
    
    (map-set elections
      { election-id: election-id }
      (merge election { is-active: false, is-closed: true })
    )
    (ok true)
  )
)

;; Certify election winner
(define-public (certify-winner (election-id uint) (winner-candidate-id uint))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
      (candidate (unwrap! (map-get? candidates { election-id: election-id, candidate-id: winner-candidate-id }) err-invalid-candidate))
    )
    (asserts! (or (is-contract-owner) (is-administrator tx-sender)) err-unauthorized)
    (asserts! (get is-closed election) err-election-active)
    
    (map-set elections
      { election-id: election-id }
      (merge election { winner-candidate-id: (some winner-candidate-id) })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get student information
(define-read-only (get-student-info (student-id uint))
  (map-get? students { student-id: student-id })
)

;; Get student by wallet
(define-read-only (get-student-by-wallet (wallet principal))
  (match (map-get? student-wallets { wallet: wallet })
    student-data (map-get? students { student-id: (get student-id student-data) })
    none
  )
)

;; Get election details
(define-read-only (get-election-details (election-id uint))
  (map-get? elections { election-id: election-id })
)

;; Get candidate information
(define-read-only (get-candidate-info (election-id uint) (candidate-id uint))
  (map-get? candidates { election-id: election-id, candidate-id: candidate-id })
)

;; Check if student has voted in an election
(define-read-only (has-student-voted (election-id uint) (student-id uint))
  (is-some (map-get? votes { election-id: election-id, student-id: student-id }))
)

;; Get vote details
(define-read-only (get-vote-details (election-id uint) (student-id uint))
  (map-get? votes { election-id: election-id, student-id: student-id })
)

;; Check if election is active
(define-read-only (is-election-active (election-id uint))
  (match (map-get? elections { election-id: election-id })
    election (and 
              (get is-active election) 
              (not (get is-closed election))
              (>= stacks-block-height (get start-block election))
              (<= stacks-block-height (get end-block election))
            )
    false
  )
)

;; Get total candidate count for election
(define-read-only (get-candidate-count (election-id uint))
  (default-to u0 (get count (map-get? election-candidate-count { election-id: election-id })))
)

;; Check if wallet is administrator
(define-read-only (is-admin (wallet principal))
  (default-to false (get is-admin (map-get? administrators { wallet: wallet })))
)

;; Get election counter
(define-read-only (get-election-counter)
  (var-get election-counter)
)

;; Get student counter
(define-read-only (get-student-counter)
  (var-get student-counter)
)

;; Get total votes cast
(define-read-only (get-total-votes-cast)
  (var-get total-votes-cast)
)

;; Get total elections created
(define-read-only (get-total-elections-created)
  (var-get total-elections-created)
)

;; Check student eligibility for election
(define-read-only (is-student-eligible (election-id uint) (student-id uint))
  (default-to true (get is-eligible (map-get? election-eligibility { election-id: election-id, student-id: student-id })))
)

;; Get election results summary
(define-read-only (get-election-results (election-id uint))
  (map-get? elections { election-id: election-id })
)

;; title: student-election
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

