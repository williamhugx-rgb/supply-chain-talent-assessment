
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-CANDIDATE-EXISTS (err u101))
(define-constant ERR-CANDIDATE-NOT-FOUND (err u102))
(define-constant ERR-INVALID-SCORE (err u103))
(define-constant ERR-ASSESSMENT-PENDING (err u104))

(define-data-var assessor principal tx-sender)
(define-data-var total-candidates uint u0)
(define-data-var assessment-nonce uint u0)

(define-map candidates
  { candidate-id: uint }
  {
    name: (string-ascii 128),
    expertise-area: (string-ascii 128),
    current-level: uint,
    assessment-status: (string-ascii 32),
    readiness-score: uint
  }
)

(define-map competency-tests
  { candidate-id: uint, test-id: uint }
  {
    test-name: (string-ascii 128),
    domain: (string-ascii 128),
    score: uint,
    max-score: uint,
    completion-date: uint
  }
)

(define-map skills-gap-analysis
  { candidate-id: uint }
  {
    current-skills: uint,
    required-skills: uint,
    gap-percentage: uint,
    identified-date: uint
  }
)

(define-map development-plans
  { candidate-id: uint }
  {
    goal-description: (string-ascii 256),
    target-completion: uint,
    progress: uint,
    approved: bool
  }
)

(define-read-only (is-assessor (caller principal))
  (is-eq caller (var-get assessor))
)

(define-public (register-candidate 
  (candidate-id uint)
  (name (string-ascii 128))
  (expertise-area (string-ascii 128))
  (current-level uint))
  (begin
    (asserts! (is-assessor tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? candidates { candidate-id: candidate-id })) ERR-CANDIDATE-EXISTS)
    (map-set candidates
      { candidate-id: candidate-id }
      {
        name: name,
        expertise-area: expertise-area,
        current-level: current-level,
        assessment-status: "pending",
        readiness-score: u0
      }
    )
    (var-set total-candidates (+ (var-get total-candidates) u1))
    (ok true)
  )
)

(define-public (record-competency-test 
  (candidate-id uint)
  (test-id uint)
  (test-name (string-ascii 128))
  (domain (string-ascii 128))
  (score uint)
  (max-score uint))
  (begin
    (asserts! (is-assessor tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? candidates { candidate-id: candidate-id })) ERR-CANDIDATE-NOT-FOUND)
    (asserts! (<= score max-score) ERR-INVALID-SCORE)
    (map-set competency-tests
      { candidate-id: candidate-id, test-id: test-id }
      {
        test-name: test-name,
        domain: domain,
        score: score,
        max-score: max-score,
        completion-date: u0
      }
    )
    (ok true)
  )
)

(define-public (analyze-skills-gap 
  (candidate-id uint)
  (current-skills uint)
  (required-skills uint))
  (begin
    (asserts! (is-assessor tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? candidates { candidate-id: candidate-id })) ERR-CANDIDATE-NOT-FOUND)
    (let ((gap-pct (if (> required-skills u0) 
                      (/ (* (- required-skills current-skills) u100) required-skills)
                      u0)))
      (map-set skills-gap-analysis
        { candidate-id: candidate-id }
        {
          current-skills: current-skills,
          required-skills: required-skills,
          gap-percentage: gap-pct,
          identified-date: u0
        }
      )
      (ok true)
    )
  )
)

(define-public (create-development-plan 
  (candidate-id uint)
  (goal-description (string-ascii 256))
  (target-completion uint))
  (begin
    (asserts! (is-assessor tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? candidates { candidate-id: candidate-id })) ERR-CANDIDATE-NOT-FOUND)
    (map-set development-plans
      { candidate-id: candidate-id }
      {
        goal-description: goal-description,
        target-completion: target-completion,
        progress: u0,
        approved: false
      }
    )
    (ok true)
  )
)

(define-public (update-readiness-score 
  (candidate-id uint)
  (score uint)
  (status (string-ascii 32)))
  (begin
    (asserts! (is-assessor tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? candidates { candidate-id: candidate-id })) ERR-CANDIDATE-NOT-FOUND)
    (asserts! (<= score u100) ERR-INVALID-SCORE)
    (let ((candidate (unwrap! (map-get? candidates { candidate-id: candidate-id }) ERR-CANDIDATE-NOT-FOUND)))
      (map-set candidates
        { candidate-id: candidate-id }
        (merge candidate { readiness-score: score, assessment-status: status })
      )
      (ok true)
    )
  )
)

(define-read-only (get-candidate-info (candidate-id uint))
  (map-get? candidates { candidate-id: candidate-id })
)

(define-read-only (get-test-result 
  (candidate-id uint)
  (test-id uint))
  (map-get? competency-tests { candidate-id: candidate-id, test-id: test-id })
)

(define-read-only (get-gap-analysis (candidate-id uint))
  (map-get? skills-gap-analysis { candidate-id: candidate-id })
)

(define-read-only (get-development-plan (candidate-id uint))
  (map-get? development-plans { candidate-id: candidate-id })
)

(define-public (approve-development-plan (candidate-id uint))
  (begin
    (asserts! (is-assessor tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? development-plans { candidate-id: candidate-id })) ERR-CANDIDATE-NOT-FOUND)
    (let ((plan (unwrap! (map-get? development-plans { candidate-id: candidate-id }) ERR-CANDIDATE-NOT-FOUND)))
      (map-set development-plans
        { candidate-id: candidate-id }
        (merge plan { approved: true })
      )
      (ok true)
    )
  )
)

