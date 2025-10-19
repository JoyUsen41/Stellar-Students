# Stellar Students Rewards v1

A Clarity smart contract for educational institutions that enables teachers to create tasks and reward students with non-transferable achievement NFTs upon completion.

## Overview

This contract implements a decentralized educational reward system where:
- **Contract Owner**: Manages teacher authorization
- **Teachers**: Create educational tasks and verify student completions
- **Students**: Complete tasks and earn achievement NFTs
- **Achievement NFTs**: Non-transferable tokens representing personal accomplishments

## Features

### 🎓 Role-Based Access Control
- Three-tier system: Contract Owner → Teachers → Students
- Principals cannot be both teachers and students
- Contract owner has full administrative control

### 📝 Task Management
- Teachers create tasks with descriptions (up to 256 characters)
- Tasks can be deactivated by their creators
- Each task tracks its creator and active status

### 🏆 Achievement System
- Non-transferable NFTs minted upon task completion
- One NFT per student per task (prevents duplicate rewards)
- Permanent record of student achievements
- SIP-009 compliant NFT implementation

### 🔒 Security Features
- Robust authorization checks
- Prevention of duplicate enrollments
- Validation of task states before verification
- Non-transferable NFTs to maintain achievement integrity

## Contract Functions

### Administrative Functions (Contract Owner Only)

#### `add-teacher`
```clarity
(add-teacher (teacher-principal principal))
```
Authorizes a new teacher to create tasks and verify completions.

**Requirements:**
- Caller must be contract owner
- Principal must not already be a teacher
- Principal must not be a student

#### `remove-teacher`
```clarity
(remove-teacher (teacher-principal principal))
```
Revokes teacher authorization.

**Requirements:**
- Caller must be contract owner
- Principal must be an existing teacher

#### `set-token-uri`
```clarity
(set-token-uri (new-uri (string-utf8 256)))
```
Updates the base URI for NFT metadata.

**Requirements:**
- Caller must be contract owner

### Teacher Functions

#### `add-student`
```clarity
(add-student (student-principal principal))
```
Enrolls a new student in the program.

**Requirements:**
- Caller must be an authorized teacher
- Principal must not already be a student
- Principal must not be a teacher

#### `remove-student`
```clarity
(remove-student (student-principal principal))
```
Removes a student from the program.

**Requirements:**
- Caller must be an authorized teacher
- Principal must be an existing student

#### `create-task`
```clarity
(create-task (description (string-utf8 256)))
```
Creates a new educational task.

**Returns:** Task ID (uint)

**Requirements:**
- Caller must be an authorized teacher

#### `deactivate-task`
```clarity
(deactivate-task (task-id uint))
```
Deactivates a task (prevents new completions).

**Requirements:**
- Caller must be the task creator
- Task must exist and be active

#### `verify-task-completion`
```clarity
(verify-task-completion (student principal) (task-id uint))
```
Verifies a student's task completion and mints an achievement NFT.

**Requirements:**
- Caller must be an authorized teacher
- Student must be enrolled
- Task must exist and be active
- Student must not have already completed this task

### Read-Only Functions

#### `get-task-details`
```clarity
(get-task-details (task-id uint))
```
Returns task information including description, creator, and active status.

**Returns:** `(optional {description: string-utf8, creator: principal, is-active: bool})`

#### `is-teacher`
```clarity
(is-teacher (who principal))
```
Checks if a principal is an authorized teacher.

**Returns:** `bool`

#### `is-student`
```clarity
(is-student (who principal))
```
Checks if a principal is an enrolled student.

**Returns:** `bool`

#### `get-student-achievement`
```clarity
(get-student-achievement (student principal) (task-id uint))
```
Gets the achievement NFT ID for a completed task.

**Returns:** `(optional uint)`

#### `get-total-tasks`
```clarity
(get-total-tasks)
```
Returns the total number of tasks created.

**Returns:** `(response uint uint)`

#### `get-total-nfts`
```clarity
(get-total-nfts)
```
Returns the total number of achievement NFTs minted.

**Returns:** `(response uint uint)`

### SIP-009 NFT Functions

#### `get-last-token-id`
Returns the ID of the most recently minted NFT.

#### `get-token-uri`
Returns the metadata URI for achievement NFTs.

#### `get-owner`
Returns the owner of a specific achievement NFT.

#### `transfer`
**Always fails** - Achievement NFTs are non-transferable.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u401 | ERR-UNAUTHORIZED | Caller lacks required permissions |
| u403 | ERR-NOT-TEACHER | Caller is not an authorized teacher |
| u404 | ERR-NOT-STUDENT | Principal is not an enrolled student |
| u405 | ERR-TASK-NOT-FOUND | Task ID does not exist |
| u406 | ERR-TASK-ALREADY-COMPLETED | Student already completed this task |
| u407 | ERR-TASK-NOT-YET-VERIFIED | (Reserved) |
| u408 | ERR-ALREADY-A-TEACHER | Principal is already a teacher |
| u409 | ERR-ALREADY-A-STUDENT | Principal is already a student |
| u410 | ERR-PRINCIPAL-IS-TEACHER | Cannot add teacher as student |
| u411 | ERR-PRINCIPAL-IS-STUDENT | Cannot add student as teacher |
| u500 | ERR-TASK-INACTIVE | Task has been deactivated |
| u501 | ERR-NON-TRANSFERABLE | Achievement NFTs cannot be transferred |
| u502 | ERR-INVALID-PRINCIPAL | Invalid principal (e.g., contract owner) |

## Usage Example

### 1. Setup (Contract Owner)
```clarity
;; Add a teacher
(contract-call? .stellar-students-rewards-v1 add-teacher 'ST1TEACHER123)
```

### 2. Enrollment (Teacher)
```clarity
;; Enroll students
(contract-call? .stellar-students-rewards-v1 add-student 'ST1STUDENT456)
(contract-call? .stellar-students-rewards-v1 add-student 'ST1STUDENT789)
```

### 3. Create Task (Teacher)
```clarity
;; Create an educational task
(contract-call? .stellar-students-rewards-v1 create-task u"Complete Chapter 3 Quiz with 80% score")
;; Returns: (ok u1)
```

### 4. Verify Completion (Teacher)
```clarity
;; Student completes the task offline, teacher verifies
(contract-call? .stellar-students-rewards-v1 verify-task-completion 'ST1STUDENT456 u1)
;; Mints achievement NFT to student
```

### 5. Check Achievement (Anyone)
```clarity
;; Check if student completed task
(contract-call? .stellar-students-rewards-v1 get-student-achievement 'ST1STUDENT456 u1)
;; Returns: (some u1) - NFT ID
```

## Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v0.31.1 or higher
- [Stacks blockchain](https://www.stacks.co/) development environment

### Testing
```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local development console
clarinet console
```

### Deployment
```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Design Decisions

### Why Non-Transferable NFTs?
Achievement NFTs represent personal accomplishments and academic integrity. Making them non-transferable ensures:
- Authenticity of student achievements
- Prevention of credential fraud
- Maintenance of educational standards

### Why Teacher-Verified Completions?
Rather than automated verification, teachers manually verify completions to:
- Allow for subjective assessment
- Accommodate various task types (essays, projects, presentations)
- Maintain academic oversight and quality control

### Role Separation
The strict separation between teachers and students prevents:
- Conflict of interest scenarios
- Self-awarding of achievements
- Unauthorized task creation by students

## Security Considerations

1. **Authorization Checks**: Every state-changing function validates caller permissions
2. **Duplicate Prevention**: Students cannot receive multiple NFTs for the same task
3. **Immutable Achievements**: Once minted, NFTs cannot be transferred or revoked
4. **Task Deactivation**: Teachers can prevent new completions for outdated tasks
5. **Principal Validation**: Contract owner cannot be enrolled as teacher or student

## Limitations

- Tasks cannot be edited after creation (only deactivated)
- No built-in grading or scoring system
- No automatic deadline enforcement
- No batch operations for multiple students
- NFT metadata is shared across all achievements (same URI template)

## Future Enhancements

Potential improvements for future versions:
- Task categories and difficulty levels
- Student leaderboards and statistics
- Batch verification for multiple students
- Task expiration dates
- Achievement tiers (bronze, silver, gold)
- Custom metadata per achievement
- Teacher reputation system

## License

[Add your license here]

## Contributing

[Add contribution guidelines here]

## Support

For questions or issues, please [add contact information or issue tracker link].

---

**Built with Clarity for the Stacks blockchain** 🚀