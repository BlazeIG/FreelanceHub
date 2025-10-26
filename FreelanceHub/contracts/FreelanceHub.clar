;; FreelanceHub - Decentralized Freelance Marketplace on Stacks
;; A trustless platform connecting clients with talent using Bitcoin security

;; Constants
(define-constant platform-admin tx-sender)
(define-constant error-admin-only (err u100))
(define-constant error-not-found (err u101))
(define-constant error-unauthorized (err u102))
(define-constant error-profile-exists (err u103))
(define-constant error-invalid-payment (err u104))
(define-constant error-project-locked (err u105))
(define-constant error-duplicate-bid (err u106))
(define-constant error-insufficient-balance (err u107))

;; Platform commission (2.5% = 250 basis points)
(define-data-var commission-rate uint u250)

;; Counters
(define-data-var project-counter uint u0)
(define-data-var bid-counter uint u0)

;; Project state constants
(define-constant STATE-ACCEPTING-BIDS u1)
(define-constant STATE-WORK-IN-PROGRESS u2)
(define-constant STATE-FINISHED u3)
(define-constant STATE-TERMINATED u4)

;; Data Maps
(define-map projects
  uint
  {
    client: principal,
    project-name: (string-ascii 100),
    requirements: (string-utf8 500),
    payment-amount: uint,
    locked-funds: uint,
    current-state: uint,
    chosen-talent: (optional principal),
    posted-at: uint,
    due-date: uint
  }
)

(define-map bids
  uint
  {
    project-id: uint,
    talent: principal,
    pitch: (string-utf8 500),
    quoted-price: uint,
    submitted-at: uint
  }
)

(define-map project-bids
  { project-id: uint, talent: principal }
  uint
)

(define-map talent-profiles
  principal
  {
    display-name: (string-ascii 50),
    about: (string-utf8 200),
    completed-projects: uint,
    lifetime-earnings: uint,
    reputation-score: uint
  }
)

;; Read-only functions
(define-read-only (get-project (project-id uint))
  (map-get? projects project-id)
)

(define-read-only (get-bid (bid-id uint))
  (map-get? bids bid-id)
)

(define-read-only (get-talent-profile (talent principal))
  (map-get? talent-profiles talent)
)

(define-read-only (get-commission-rate)
  (var-get commission-rate)
)

(define-read-only (check-bid-exists (project-id uint) (talent principal))
  (is-some (map-get? project-bids { project-id: project-id, talent: talent }))
)

(define-read-only (get-block-height)
  stacks-block-height
)

;; Public functions

;; Create talent profile
(define-public (register-talent (display-name (string-ascii 50)) (about (string-utf8 200)))
  (let
    (
      (current-profile (map-get? talent-profiles tx-sender))
    )
    (asserts! (is-none current-profile) error-profile-exists)
    (ok (map-set talent-profiles tx-sender {
      display-name: display-name,
      about: about,
      completed-projects: u0,
      lifetime-earnings: u0,
      reputation-score: u0
    }))
  )
)

;; Post a new project
(define-public (create-project 
  (project-name (string-ascii 100))
  (requirements (string-utf8 500))
  (payment-amount uint)
  (due-date uint))
  (let
    (
      (project-id (+ (var-get project-counter) u1))
    )
    (asserts! (> payment-amount u0) error-invalid-payment)
    
    ;; Lock funds in contract escrow
    (try! (stx-transfer? payment-amount tx-sender (as-contract tx-sender)))
    
    (map-set projects project-id {
      client: tx-sender,
      project-name: project-name,
      requirements: requirements,
      payment-amount: payment-amount,
      locked-funds: payment-amount,
      current-state: STATE-ACCEPTING-BIDS,
      chosen-talent: none,
      posted-at: stacks-block-height,
      due-date: due-date
    })
    
    (var-set project-counter project-id)
    (ok project-id)
  )
)

;; Submit a bid for a project
(define-public (submit-bid
  (project-id uint)
  (pitch (string-utf8 500))
  (quoted-price uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) error-not-found))
      (bid-id (+ (var-get bid-counter) u1))
    )
    (asserts! (is-eq (get current-state project) STATE-ACCEPTING-BIDS) error-project-locked)
    (asserts! (not (check-bid-exists project-id tx-sender)) error-duplicate-bid)
    (asserts! (<= quoted-price (get payment-amount project)) error-invalid-payment)
    
    (map-set bids bid-id {
      project-id: project-id,
      talent: tx-sender,
      pitch: pitch,
      quoted-price: quoted-price,
      submitted-at: stacks-block-height
    })
    
    (map-set project-bids 
      { project-id: project-id, talent: tx-sender }
      bid-id
    )
    
    (var-set bid-counter bid-id)
    (ok bid-id)
  )
)

;; Client selects winning talent
(define-public (award-project (project-id uint) (talent principal))
  (let
    (
      (project (unwrap! (map-get? projects project-id) error-not-found))
    )
    (asserts! (is-eq tx-sender (get client project)) error-unauthorized)
    (asserts! (is-eq (get current-state project) STATE-ACCEPTING-BIDS) error-project-locked)
    (asserts! (check-bid-exists project-id talent) error-not-found)
    
    (map-set projects project-id (merge project {
      current-state: STATE-WORK-IN-PROGRESS,
      chosen-talent: (some talent)
    }))
    
    (ok true)
  )
)

;; Mark project complete and release funds
(define-public (finalize-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) error-not-found))
      (talent (unwrap! (get chosen-talent project) error-not-found))
      (total-locked (get locked-funds project))
      (commission (/ (* total-locked (var-get commission-rate)) u10000))
      (talent-payment (- total-locked commission))
      (talent-info (default-to 
        { display-name: "", about: u"", completed-projects: u0, lifetime-earnings: u0, reputation-score: u0 }
        (map-get? talent-profiles talent)))
    )
    (asserts! (is-eq tx-sender (get client project)) error-unauthorized)
    (asserts! (is-eq (get current-state project) STATE-WORK-IN-PROGRESS) error-project-locked)
    
    ;; Send payment to talent
    (try! (as-contract (stx-transfer? talent-payment tx-sender talent)))
    
    ;; Send commission to platform
    (try! (as-contract (stx-transfer? commission tx-sender platform-admin)))
    
    ;; Update project state
    (map-set projects project-id (merge project { current-state: STATE-FINISHED }))
    
    ;; Update talent statistics
    (map-set talent-profiles talent (merge talent-info {
      completed-projects: (+ (get completed-projects talent-info) u1),
      lifetime-earnings: (+ (get lifetime-earnings talent-info) talent-payment)
    }))
    
    (ok true)
  )
)

;; Cancel project and return escrow
(define-public (terminate-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) error-not-found))
      (refund-amount (get locked-funds project))
    )
    (asserts! (is-eq tx-sender (get client project)) error-unauthorized)
    (asserts! (is-eq (get current-state project) STATE-ACCEPTING-BIDS) error-project-locked)
    
    ;; Return escrow to client
    (try! (as-contract (stx-transfer? refund-amount tx-sender (get client project))))
    
    ;; Update project state
    (map-set projects project-id (merge project { 
      current-state: STATE-TERMINATED,
      locked-funds: u0
    }))
    
    (ok true)
  )
)

;; Admin: Adjust platform commission
(define-public (update-commission (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender platform-admin) error-admin-only)
    (asserts! (<= new-rate u1000) error-invalid-payment) ;; Maximum 10%
    (var-set commission-rate new-rate)
    (ok true)
  )
)