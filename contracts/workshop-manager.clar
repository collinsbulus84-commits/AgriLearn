;; AgriLearn Workshop Manager Contract
;; Workshop creation, management, and attendance verification

;; Error constants
(define-constant ERR-NOT-AUTHORIZED u200)
(define-constant ERR-WORKSHOP-NOT-FOUND u201)
(define-constant ERR-INVALID-CAPACITY u202)
(define-constant ERR-WORKSHOP-FULL u203)
(define-constant ERR-REGISTRATION-CLOSED u204)
(define-constant ERR-ALREADY-REGISTERED u205)
(define-constant ERR-INSTRUCTOR-NOT-FOUND u206)
(define-constant ERR-INVALID-SCHEDULE u207)
(define-constant ERR-WORKSHOP-ENDED u208)
(define-constant ERR-NOT-REGISTERED u209)
(define-constant ERR-ATTENDANCE-MARKED u210)
(define-constant ERR-INVALID-PARAMETERS u211)

;; Workshop status constants
(define-constant STATUS-SCHEDULED u0)
(define-constant STATUS-REGISTRATION-OPEN u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-CANCELLED u4)

;; Workshop category constants
(define-constant CATEGORY-CROP-PRODUCTION u0)
(define-constant CATEGORY-LIVESTOCK u1)
(define-constant CATEGORY-SUSTAINABLE-AGRICULTURE u2)
(define-constant CATEGORY-FARM-BUSINESS u3)
(define-constant CATEGORY-TECHNOLOGY u4)

;; Skill level constants
(define-constant LEVEL-BEGINNER u0)
(define-constant LEVEL-INTERMEDIATE u1)
(define-constant LEVEL-ADVANCED u2)
(define-constant LEVEL-EXPERT u3)

;; Data variables
(define-data-var platform-owner principal tx-sender)
(define-data-var workshop-counter uint u0)
(define-data-var total-workshops-created uint u0)
(define-data-var total-attendees uint u0)
(define-data-var total-instructors uint u0)

;; Workshop structure
(define-map workshops uint {
    title: (string-ascii 100),
    description: (string-ascii 500),
    instructor: principal,
    category: uint,
    skill-level: uint,
    max-capacity: uint,
    current-enrollments: uint,
    start-time: uint,
    end-time: uint,
    duration-hours: uint,
    location: (string-ascii 100),
    status: uint,
    created-at: uint,
    registration-deadline: uint,
    materials-required: (list 10 (string-ascii 50)),
    prerequisites: (list 5 (string-ascii 100)),
    certificate-offered: bool
})

;; Instructor profiles
(define-map instructor-profiles principal {
    name: (string-ascii 100),
    bio: (string-ascii 500),
    specializations: (list 5 uint),
    qualifications: (list 10 (string-ascii 100)),
    workshops-conducted: uint,
    average-rating: uint,
    total-ratings: uint,
    is-verified: bool,
    joined-at: uint,
    last-activity: uint
})

;; Workshop registrations
(define-map workshop-registrations { workshop-id: uint, farmer: principal } {
    registered-at: uint,
    attendance-confirmed: bool,
    completion-status: bool,
    feedback-submitted: bool,
    certificate-issued: bool
})

;; Workshop attendance tracking
(define-map workshop-attendance { workshop-id: uint, farmer: principal } {
    marked-at: uint,
    attendance-percentage: uint,
    participation-score: uint,
    notes: (optional (string-ascii 200))
})

;; Workshop feedback and ratings
(define-map workshop-feedback { workshop-id: uint, farmer: principal } {
    overall-rating: uint,
    content-rating: uint,
    instructor-rating: uint,
    organization-rating: uint,
    comments: (optional (string-ascii 300)),
    would-recommend: bool,
    submitted-at: uint
})

;; Workshop materials and resources
(define-map workshop-materials uint {
    title: (string-ascii 100),
    description: (string-ascii 200),
    resource-links: (list 10 (string-ascii 100)),
    downloadable-content: (list 5 (string-ascii 100)),
    reading-materials: (list 5 (string-ascii 100))
})

;; Schedule management
(define-map instructor-schedules principal {
    upcoming-workshops: (list 20 uint),
    completed-workshops: (list 50 uint),
    availability-windows: (list 30 uint),
    blocked-dates: (list 10 uint)
})

;; Workshop analytics
(define-map workshop-analytics uint {
    total-registrations: uint,
    actual-attendance: uint,
    completion-rate: uint,
    average-rating: uint,
    total-feedback: uint,
    no-show-rate: uint,
    repeat-attendees: uint
})

;; Read-only functions
(define-read-only (get-workshop (workshop-id uint))
    (map-get? workshops workshop-id)
)

(define-read-only (get-instructor-profile (instructor principal))
    (map-get? instructor-profiles instructor)
)

(define-read-only (get-workshop-registration (workshop-id uint) (farmer principal))
    (map-get? workshop-registrations { workshop-id: workshop-id, farmer: farmer })
)

(define-read-only (get-workshop-attendance (workshop-id uint) (farmer principal))
    (map-get? workshop-attendance { workshop-id: workshop-id, farmer: farmer })
)

(define-read-only (get-workshop-feedback (workshop-id uint) (farmer principal))
    (map-get? workshop-feedback { workshop-id: workshop-id, farmer: farmer })
)

(define-read-only (get-workshop-materials (workshop-id uint))
    (map-get? workshop-materials workshop-id)
)

(define-read-only (get-instructor-schedule (instructor principal))
    (map-get? instructor-schedules instructor)
)

(define-read-only (get-workshop-analytics (workshop-id uint))
    (map-get? workshop-analytics workshop-id)
)

(define-read-only (get-platform-stats)
    {
        total-workshops: (var-get total-workshops-created),
        total-attendees: (var-get total-attendees),
        total-instructors: (var-get total-instructors),
        platform-owner: (var-get platform-owner)
    }
)

(define-read-only (is-workshop-available (workshop-id uint))
    (match (map-get? workshops workshop-id)
        workshop-data (and 
            (is-eq (get status workshop-data) STATUS-REGISTRATION-OPEN)
            (< (get current-enrollments workshop-data) (get max-capacity workshop-data))
            (< stacks-block-height (get registration-deadline workshop-data))
        )
        false
    )
)

;; Private helper functions
(define-private (update-workshop-analytics (workshop-id uint) (action (string-ascii 20)))
    (let 
        (
            (current-analytics (default-to 
                { total-registrations: u0, actual-attendance: u0, completion-rate: u0,
                  average-rating: u0, total-feedback: u0, no-show-rate: u0, repeat-attendees: u0 }
                (map-get? workshop-analytics workshop-id)
            ))
        )
        (if (is-eq action "registration")
            (map-set workshop-analytics workshop-id
                (merge current-analytics {
                    total-registrations: (+ (get total-registrations current-analytics) u1)
                })
            )
            (if (is-eq action "attendance")
                (map-set workshop-analytics workshop-id
                    (merge current-analytics {
                        actual-attendance: (+ (get actual-attendance current-analytics) u1)
                    })
                )
                true
            )
        )
        (ok true)
    )
)

;; Public functions

;; Register as an instructor
(define-public (register-instructor 
    (name (string-ascii 100))
    (bio (string-ascii 500))
    (specializations (list 5 uint))
    (qualifications (list 10 (string-ascii 100)))
)
    (let 
        (
            (instructor-id tx-sender)
        )
        (asserts! (is-none (map-get? instructor-profiles instructor-id)) (err ERR-ALREADY-REGISTERED))
        
        ;; Create instructor profile
        (map-set instructor-profiles instructor-id {
            name: name,
            bio: bio,
            specializations: specializations,
            qualifications: qualifications,
            workshops-conducted: u0,
            average-rating: u0,
            total-ratings: u0,
            is-verified: false,
            joined-at: stacks-block-height,
            last-activity: stacks-block-height
        })
        
        ;; Initialize schedule
        (map-set instructor-schedules instructor-id {
            upcoming-workshops: (list),
            completed-workshops: (list),
            availability-windows: (list),
            blocked-dates: (list)
        })
        
        ;; Update platform stats
        (var-set total-instructors (+ (var-get total-instructors) u1))
        
        (ok instructor-id)
    )
)

;; Create new workshop
(define-public (create-workshop 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category uint)
    (skill-level uint)
    (max-capacity uint)
    (start-time uint)
    (duration-hours uint)
    (location (string-ascii 100))
    (materials-required (list 10 (string-ascii 50)))
    (prerequisites (list 5 (string-ascii 100)))
    (registration-deadline uint)
)
    (let 
        (
            (workshop-id (+ (var-get workshop-counter) u1))
            (instructor tx-sender)
            (end-time (+ start-time (* duration-hours u144))) ;; Approximate blocks per hour
        )
        ;; Validate instructor
        (asserts! (is-some (map-get? instructor-profiles instructor)) (err ERR-INSTRUCTOR-NOT-FOUND))
        
        ;; Validate inputs
        (asserts! (> max-capacity u0) (err ERR-INVALID-CAPACITY))
        (asserts! (> start-time stacks-block-height) (err ERR-INVALID-SCHEDULE))
        (asserts! (<= category CATEGORY-TECHNOLOGY) (err ERR-NOT-AUTHORIZED))
        (asserts! (<= skill-level LEVEL-EXPERT) (err ERR-NOT-AUTHORIZED))
        (asserts! (< registration-deadline start-time) (err ERR-INVALID-SCHEDULE))
        
        ;; Create workshop
        (map-set workshops workshop-id {
            title: title,
            description: description,
            instructor: instructor,
            category: category,
            skill-level: skill-level,
            max-capacity: max-capacity,
            current-enrollments: u0,
            start-time: start-time,
            end-time: end-time,
            duration-hours: duration-hours,
            location: location,
            status: STATUS-REGISTRATION-OPEN,
            created-at: stacks-block-height,
            registration-deadline: registration-deadline,
            materials-required: materials-required,
            prerequisites: prerequisites,
            certificate-offered: true
        })
        
        ;; Initialize analytics
        (map-set workshop-analytics workshop-id {
            total-registrations: u0,
            actual-attendance: u0,
            completion-rate: u0,
            average-rating: u0,
            total-feedback: u0,
            no-show-rate: u0,
            repeat-attendees: u0
        })
        
        ;; Update counters
        (var-set workshop-counter workshop-id)
        (var-set total-workshops-created (+ (var-get total-workshops-created) u1))
        
        ;; Update instructor schedule
        (let 
            (
                (current-schedule (default-to 
                    { upcoming-workshops: (list), completed-workshops: (list),
                      availability-windows: (list), blocked-dates: (list) }
                    (map-get? instructor-schedules instructor)
                ))
            )
            (map-set instructor-schedules instructor
                (merge current-schedule {
                    upcoming-workshops: (unwrap! (as-max-len? 
                        (append (get upcoming-workshops current-schedule) workshop-id) u20) 
                        (err ERR-INVALID-CAPACITY)
                    )
                })
            )
        )
        
        (ok workshop-id)
    )
)

;; Register for workshop
(define-public (register-for-workshop (workshop-id uint))
    (let 
        (
            (farmer tx-sender)
            (workshop-data (unwrap! (map-get? workshops workshop-id) (err ERR-WORKSHOP-NOT-FOUND)))
        )
        ;; Validate registration conditions
        (asserts! (is-workshop-available workshop-id) (err ERR-REGISTRATION-CLOSED))
        (asserts! (is-none (map-get? workshop-registrations { workshop-id: workshop-id, farmer: farmer })) (err ERR-ALREADY-REGISTERED))
        
        ;; Register farmer
        (map-set workshop-registrations { workshop-id: workshop-id, farmer: farmer } {
            registered-at: stacks-block-height,
            attendance-confirmed: false,
            completion-status: false,
            feedback-submitted: false,
            certificate-issued: false
        })
        
        ;; Update workshop enrollment
        (map-set workshops workshop-id
            (merge workshop-data {
                current-enrollments: (+ (get current-enrollments workshop-data) u1)
            })
        )
        
        ;; Update analytics
        (unwrap! (update-workshop-analytics workshop-id "registration") (err ERR-INVALID-PARAMETERS))
        
        ;; Update platform stats
        (var-set total-attendees (+ (var-get total-attendees) u1))
        
        (ok true)
    )
)

;; Mark attendance for workshop
(define-public (mark-attendance 
    (workshop-id uint)
    (farmer principal)
    (attendance-percentage uint)
    (participation-score uint)
    (notes (optional (string-ascii 200)))
)
    (let 
        (
            (workshop-data (unwrap! (map-get? workshops workshop-id) (err ERR-WORKSHOP-NOT-FOUND)))
            (registration (unwrap! (map-get? workshop-registrations { workshop-id: workshop-id, farmer: farmer }) (err ERR-NOT-REGISTERED)))
        )
        ;; Verify instructor authorization
        (asserts! (is-eq tx-sender (get instructor workshop-data)) (err ERR-NOT-AUTHORIZED))
        
        ;; Check if attendance already marked
        (asserts! (is-none (map-get? workshop-attendance { workshop-id: workshop-id, farmer: farmer })) (err ERR-ATTENDANCE-MARKED))
        
        ;; Mark attendance
        (map-set workshop-attendance { workshop-id: workshop-id, farmer: farmer } {
            marked-at: stacks-block-height,
            attendance-percentage: attendance-percentage,
            participation-score: participation-score,
            notes: notes
        })
        
        ;; Update registration status
        (map-set workshop-registrations { workshop-id: workshop-id, farmer: farmer }
            (merge registration {
                attendance-confirmed: true,
                completion-status: (>= attendance-percentage u75) ;; 75% attendance required
            })
        )
        
        ;; Update analytics
        (unwrap! (update-workshop-analytics workshop-id "attendance") (err ERR-INVALID-PARAMETERS))
        
        (ok true)
    )
)

;; Submit feedback for workshop
(define-public (submit-feedback 
    (workshop-id uint)
    (overall-rating uint)
    (content-rating uint)
    (instructor-rating uint)
    (organization-rating uint)
    (comments (optional (string-ascii 300)))
    (would-recommend bool)
)
    (let 
        (
            (farmer tx-sender)
            (registration (unwrap! (map-get? workshop-registrations { workshop-id: workshop-id, farmer: farmer }) (err ERR-NOT-REGISTERED)))
        )
        ;; Verify attendance and completion
        (asserts! (get attendance-confirmed registration) (err ERR-NOT-AUTHORIZED))
        (asserts! (not (get feedback-submitted registration)) (err ERR-ALREADY-REGISTERED))
        
        ;; Submit feedback
        (map-set workshop-feedback { workshop-id: workshop-id, farmer: farmer } {
            overall-rating: overall-rating,
            content-rating: content-rating,
            instructor-rating: instructor-rating,
            organization-rating: organization-rating,
            comments: comments,
            would-recommend: would-recommend,
            submitted-at: stacks-block-height
        })
        
        ;; Update registration status
        (map-set workshop-registrations { workshop-id: workshop-id, farmer: farmer }
            (merge registration { feedback-submitted: true })
        )
        
        ;; Update workshop analytics
        (let 
            (
                (current-analytics (unwrap! (map-get? workshop-analytics workshop-id) (err ERR-WORKSHOP-NOT-FOUND)))
                (new-total-feedback (+ (get total-feedback current-analytics) u1))
                (current-avg (get average-rating current-analytics))
                (new-avg (if (is-eq (get total-feedback current-analytics) u0)
                    overall-rating
                    (/ (+ (* current-avg (get total-feedback current-analytics)) overall-rating) new-total-feedback)
                ))
            )
            (map-set workshop-analytics workshop-id
                (merge current-analytics {
                    total-feedback: new-total-feedback,
                    average-rating: new-avg
                })
            )
        )
        
        (ok true)
    )
)

;; Update workshop status
(define-public (update-workshop-status (workshop-id uint) (new-status uint))
    (let 
        (
            (workshop-data (unwrap! (map-get? workshops workshop-id) (err ERR-WORKSHOP-NOT-FOUND)))
        )
        ;; Verify instructor authorization
        (asserts! (is-eq tx-sender (get instructor workshop-data)) (err ERR-NOT-AUTHORIZED))
        (asserts! (<= new-status STATUS-CANCELLED) (err ERR-NOT-AUTHORIZED))
        
        ;; Update status
        (map-set workshops workshop-id
            (merge workshop-data { status: new-status })
        )
        
        ;; Update instructor stats if completed
        (if (is-eq new-status STATUS-COMPLETED)
            (let 
                (
                    (instructor-profile (unwrap! (map-get? instructor-profiles (get instructor workshop-data)) (err ERR-INSTRUCTOR-NOT-FOUND)))
                )
                (map-set instructor-profiles (get instructor workshop-data)
                    (merge instructor-profile {
                        workshops-conducted: (+ (get workshops-conducted instructor-profile) u1),
                        last-activity: stacks-block-height
                    })
                )
            )
            true
        )
        
        (ok true)
    )
)

;; title: workshop-manager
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

