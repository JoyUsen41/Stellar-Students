;; stellar-students-rewards-v1
;; This contract allows authorized teachers to create educational tasks and reward students
;; with non-transferable achievement NFTs upon completion.

;; --- Trait Definitions ---
(define-trait admin-trait
  ((is-owner (principal) (response bool uint))))

;; --- Constants and Errors ---
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-TEACHER (err u403))
(define-constant ERR-NOT-STUDENT (err u404))
(define-constant ERR-TASK-NOT-FOUND (err u405))
(define-constant ERR-TASK-ALREADY-COMPLETED (err u406))
(define-constant ERR-TASK-NOT-YET-VERIFIED (err u407))
(define-constant ERR-ALREADY-A-TEACHER (err u408))
(define-constant ERR-ALREADY-A-STUDENT (err u409))
(define-constant ERR-PRINCIPAL-IS-TEACHER (err u410))
(define-constant ERR-PRINCIPAL-IS-STUDENT (err u411))
(define-constant ERR-TASK-INACTIVE (err u500))
(define-constant ERR-NON-TRANSFERABLE (err u501))
(define-constant ERR-INVALID-PRINCIPAL (err u502))

;; --- Data Variables and Maps ---

;; The URI for the NFT metadata. Can be updated by the contract owner.
(define-data-var metadata-uri (string-utf8 256) u"https://example.com/stellar-students/{id}.json")

;; A map to store authorized teacher principals.
(define-map teachers principal bool)

;; A map to store enrolled student principals.
(define-map students principal bool)

;; Counter for task IDs.
(define-data-var last-task-id uint u0)

;; A map to define tasks. Key: task ID, Value: Task struct.
(define-map tasks uint {
  description: (string-utf8 256),
  creator: principal,
  is-active: bool
})

;; A map to track student task completion. Key: tuple with space separator, Value: NFT ID.
(define-map student-task-completions {student: principal, task-id: uint} uint)


;; --- NFT Definition ---
;; This is a non-fungible token representing a student's achievement.
(define-non-fungible-token stellar-student-achievement uint)

;; The last token ID used for the NFT.
(define-data-var last-nft-id uint u0)


;; --- Private Functions ---

;; A helper function to check if the caller is the contract owner.
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; A helper function to mint a new achievement NFT to a student.
(define-private (mint-achievement (student principal) (task-id uint))
  (let ((new-nft-id (+ (var-get last-nft-id) u1)))
    (try! (nft-mint? stellar-student-achievement new-nft-id student))
    (var-set last-nft-id new-nft-id)
    (map-set student-task-completions {student: student, task-id: task-id} new-nft-id)
    (print {message: "Minted achievement NFT", student: student, task-id: task-id, nft-id: new-nft-id})
    (ok new-nft-id)
  )
)


;; --- Administrative Functions ---

;; Allows the contract owner to add a new teacher.
(define-public (add-teacher (teacher-principal principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (asserts! (not (is-eq teacher-principal CONTRACT-OWNER)) ERR-INVALID-PRINCIPAL)
    (asserts! (not (default-to false (map-get? teachers teacher-principal))) ERR-ALREADY-A-TEACHER)
    (asserts! (not (default-to false (map-get? students teacher-principal))) ERR-PRINCIPAL-IS-STUDENT)
    (map-set teachers teacher-principal true)
    (print {message: "Teacher added", teacher: teacher-principal})
    (ok true)
  )
)

;; Allows the contract owner to revoke a teacher's access.
(define-public (remove-teacher (teacher-principal principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (asserts! (default-to false (map-get? teachers teacher-principal)) ERR-NOT-TEACHER)
    (map-delete teachers teacher-principal)
    (print {message: "Teacher removed", teacher: teacher-principal})
    (ok true)
  )
)

;; Allows a teacher to enroll a new student.
(define-public (add-student (student-principal principal))
  (begin
    (asserts! (default-to false (map-get? teachers tx-sender)) ERR-NOT-TEACHER)
    (asserts! (not (is-eq student-principal CONTRACT-OWNER)) ERR-INVALID-PRINCIPAL)
    (asserts! (not (default-to false (map-get? students student-principal))) ERR-ALREADY-A-STUDENT)
    (asserts! (not (default-to false (map-get? teachers student-principal))) ERR-PRINCIPAL-IS-TEACHER)
    (map-set students student-principal true)
    (print {message: "Student enrolled", student: student-principal, teacher: tx-sender})
    (ok true)
  )
)

;; Allows a teacher to remove a student.
(define-public (remove-student (student-principal principal))
  (begin
    (asserts! (default-to false (map-get? teachers tx-sender)) ERR-NOT-TEACHER)
    (asserts! (default-to false (map-get? students student-principal)) ERR-NOT-STUDENT)
    (map-delete students student-principal)
    (print {message: "Student removed", student: student-principal, teacher: tx-sender})
    (ok true)
  )
)

;; Allows the contract owner to update the base URI for NFT metadata.
(define-public (set-token-uri (new-uri (string-utf8 256)))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (var-set metadata-uri new-uri)
    (print {message: "Token URI updated", uri: new-uri})
    (ok true)
  )
)


;; --- Teacher Functions ---

;; Allows an authorized teacher to create a new task.
(define-public (create-task (description (string-utf8 256)))
  (begin
    (asserts! (default-to false (map-get? teachers tx-sender)) ERR-NOT-TEACHER)
    (let ((new-task-id (+ (var-get last-task-id) u1)))
      (map-set tasks new-task-id {
        description: description,
        creator: tx-sender,
        is-active: true
      })
      (var-set last-task-id new-task-id)
      (print {message: "New task created", task-id: new-task-id, description: description, creator: tx-sender})
      (ok new-task-id)
    )
  )
)

;; Allows a teacher to deactivate a task they created.
(define-public (deactivate-task (task-id uint))
  (let ((task (unwrap! (map-get? tasks task-id) ERR-TASK-NOT-FOUND)))
    (asserts! (is-eq (get creator task) tx-sender) ERR-UNAUTHORIZED)
    (asserts! (get is-active task) ERR-TASK-INACTIVE)
    (map-set tasks task-id (merge task {is-active: false}))
    (print {message: "Task deactivated", task-id: task-id})
    (ok true)
  )
)

;; Allows a teacher to verify that a student has completed a task, which mints the reward NFT.
(define-public (verify-task-completion (student principal) (task-id uint))
  (let (
    (task-details (unwrap! (map-get? tasks task-id) ERR-TASK-NOT-FOUND))
  )
    (asserts! (default-to false (map-get? teachers tx-sender)) ERR-NOT-TEACHER)
    (asserts! (default-to false (map-get? students student)) ERR-NOT-STUDENT)
    (asserts! (get is-active task-details) ERR-TASK-INACTIVE)
    (asserts! (is-none (map-get? student-task-completions {student: student, task-id: task-id})) ERR-TASK-ALREADY-COMPLETED)
    (try! (mint-achievement student task-id))
    (ok true)
  )
)


;; --- Read-Only Functions ---

;; Gets the details for a specific task.
(define-read-only (get-task-details (task-id uint))
  (map-get? tasks task-id)
)

;; Checks if a principal is a registered teacher.
(define-read-only (is-teacher (who principal))
  (default-to false (map-get? teachers who))
)

;; Checks if a principal is a registered student.
(define-read-only (is-student (who principal))
  (default-to false (map-get? students who))
)

;; Gets the achievement NFT ID for a completed task by a student.
(define-read-only (get-student-achievement (student principal) (task-id uint))
  (map-get? student-task-completions {student: student, task-id: task-id})
)

;; Gets the total number of tasks created.
(define-read-only (get-total-tasks)
  (ok (var-get last-task-id))
)

;; Gets the total number of NFTs minted.
(define-read-only (get-total-nfts)
  (ok (var-get last-nft-id))
)


;; --- SIP-009 NFT Trait Implementation ---

;; Gets the last token ID.
(define-read-only (get-last-token-id)
  (ok (var-get last-nft-id))
)

;; Gets the token URI for a specific NFT.
(define-read-only (get-token-uri (token-id uint))
  (ok (some (var-get metadata-uri)))
)

;; Gets the owner of a specific NFT.
(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? stellar-student-achievement token-id))
)

;; This is a non-transferable NFT to represent personal achievements.
;; The transfer function will always fail.
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  ERR-NON-TRANSFERABLE
)