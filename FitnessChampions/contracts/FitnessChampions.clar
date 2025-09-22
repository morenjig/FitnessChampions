;; FitnessChampions
;; An athletic training and fitness achievement smart contract with energy-based rewards

(define-non-fungible-token training-medal uint)
(define-non-fungible-token energy-crystal uint)

(define-map workout-programs 
    { program-id: uint } 
    { 
        training-focus: (string-ascii 50),
        session-start: uint,
        max-athletes: uint,
        current-athletes: uint,
        energy-reward: uint,
        discipline-types: (list 10 (string-ascii 20))
    }
)

(define-map athlete-medals 
    { athlete: principal } 
    { medals: (list 100 uint) }
)

(define-map athlete-energy
    { athlete: principal }
    { 
        total-energy: uint,
        expended-energy: uint,
        discipline-synergy: (list 10 uint)
    }
)

(define-map program-athletes
    { program-id: uint }
    { athletes: (list 1000 principal) }
)

(define-map discipline-boosters
    { discipline-type: (string-ascii 20) }
    { booster-intensity: uint }
)

(define-data-var medal-counter uint u0)
(define-data-var program-counter uint u0)

;; Error constants
(define-constant ERR-ACCESS-FORBIDDEN (err u100))
(define-constant ERR-PROGRAM-MAXED (err u101))
(define-constant ERR-ALREADY-REGISTERED (err u102))
(define-constant ERR-INSUFFICIENT-ENERGY (err u103))
(define-constant ERR-ENERGY-BOOST-FAILED (err u104))
(define-constant ERR-INVALID-PROGRAM-PARAMS (err u105))
(define-constant ERR-DISCIPLINE-NOT-EXISTS (err u106))
(define-constant ERR-INVALID-DISCIPLINE-TYPE (err u107))

;; Validation Constants
(define-constant MAX-TRAINING-FOCUS-LENGTH u50)
(define-constant MAX-ATHLETES u1000)
(define-constant MAX-ENERGY-REWARD u10000)
(define-constant MAX-DISCIPLINE-TYPES u10)
(define-constant MAX-BOOSTER-INTENSITY u5)
(define-constant MAX-DISCIPLINE-TYPE-LENGTH u20)

;; Administrative Functions

(define-public (configure-discipline-booster 
    (discipline-type (string-ascii 20)) 
    (intensity uint))
    (begin
        ;; Validate discipline-type
        (asserts! 
            (and 
                (> (len discipline-type) u0)
                (<= (len discipline-type) MAX-DISCIPLINE-TYPE-LENGTH))
            ERR-INVALID-DISCIPLINE-TYPE)

        ;; Validate intensity
        (asserts! 
            (and 
                (> intensity u0)
                (<= intensity MAX-BOOSTER-INTENSITY))
            ERR-INVALID-PROGRAM-PARAMS)

        (try! (validate-fitness-coach))
        (map-set discipline-boosters 
            { discipline-type: discipline-type }
            { booster-intensity: intensity })
        (ok discipline-type)))

(define-public (launch-workout-program 
    (training-focus (string-ascii 50)) 
    (session-start uint) 
    (max-athletes uint) 
    (energy-reward uint)
    (discipline-types (list 10 (string-ascii 20))))
    ;; Input validation
    (begin
        ;; Validate training focus length
        (asserts! 
            (and 
                (> (len training-focus) u0)
                (<= (len training-focus) MAX-TRAINING-FOCUS-LENGTH))
            ERR-INVALID-PROGRAM-PARAMS)

        ;; Validate discipline types
        (asserts! 
            (<= (len discipline-types) MAX-DISCIPLINE-TYPES) 
            ERR-INVALID-PROGRAM-PARAMS)

        ;; Validate session start (ensure it's a future date)
        (asserts! (> session-start block-height) ERR-INVALID-PROGRAM-PARAMS)

        ;; Validate max athletes
        (asserts! 
            (and 
                (> max-athletes u0)
                (<= max-athletes MAX-ATHLETES))
            ERR-INVALID-PROGRAM-PARAMS)

        ;; Validate energy reward
        (asserts! 
            (and 
                (> energy-reward u0)
                (<= energy-reward MAX-ENERGY-REWARD))
            ERR-INVALID-PROGRAM-PARAMS)

        ;; Proceed with program creation
        (let ((program-id (+ (var-get program-counter) u1)))
            (try! (validate-fitness-coach))
            (map-set workout-programs 
                { program-id: program-id }
                {
                    training-focus: training-focus,
                    session-start: session-start,
                    max-athletes: max-athletes,
                    current-athletes: u0,
                    energy-reward: energy-reward,
                    discipline-types: discipline-types
                })
            (var-set program-counter program-id)
            (ok program-id))))

(define-public (register-for-training (program-id uint))
    (let ((program (unwrap! (map-get? workout-programs { program-id: program-id }) (err u404)))
          (current-count (get current-athletes program))
          (max-count (get max-athletes program)))
        
        ;; Check if program is full
        (asserts! (< current-count max-count) ERR-PROGRAM-MAXED)
        
        ;; Check if athlete has already registered
        (asserts! (has-not-registered tx-sender program-id) ERR-ALREADY-REGISTERED)
        
        ;; Mint medal and calculate discipline energy
        (let ((medal-id (+ (var-get medal-counter) u1))
              (energy-result (calculate-discipline-energy 
                  tx-sender 
                  (get energy-reward program) 
                  (get discipline-types program))))
            
            ;; Ensure energy was boosted successfully
            (unwrap! energy-result ERR-ENERGY-BOOST-FAILED)
            
            ;; Update medal counter
            (var-set medal-counter medal-id)
            
            ;; Mint NFT medal
            (try! (nft-mint? training-medal medal-id tx-sender))
            
            ;; Update athlete medals
            (map-set athlete-medals
                { athlete: tx-sender }
                { medals: (append-medal (default-to (list) (get medals (map-get? athlete-medals { athlete: tx-sender }))) medal-id) })
            
            ;; Update program athletes
            (map-set workout-programs 
                { program-id: program-id }
                (merge program { current-athletes: (+ current-count u1) }))
            
            (ok medal-id))))

(define-public (expend-energy (points uint))
    (let ((athlete-info (unwrap! (map-get? athlete-energy { athlete: tx-sender }) (err u404)))
          (available-energy (- (get total-energy athlete-info) (get expended-energy athlete-info))))
        
        ;; Check if athlete has enough energy
        (asserts! (>= available-energy points) ERR-INSUFFICIENT-ENERGY)
        
        ;; Update expended energy
        (map-set athlete-energy
            { athlete: tx-sender }
            { 
                total-energy: (get total-energy athlete-info),
                expended-energy: (+ (get expended-energy athlete-info) points),
                discipline-synergy: (get discipline-synergy athlete-info)
            })
        
        (ok points)))

;; Helper Functions

(define-private (validate-fitness-coach)
    (ok (asserts! (is-eq tx-sender contract-caller) ERR-ACCESS-FORBIDDEN)))

(define-private (has-not-registered (athlete principal) (program-id uint))
    (is-none (index-of 
        (default-to (list) 
            (get athletes (map-get? program-athletes { program-id: program-id })))
        athlete)))

(define-private (append-medal (medals (list 100 uint)) (medal-id uint))
    (unwrap! (as-max-len? (append medals medal-id) u100) medals))

(define-private (calculate-discipline-energy 
    (athlete principal) 
    (base-energy uint)
    (program-disciplines (list 10 (string-ascii 20))))
    (let ((current-energy (default-to 
            { 
                total-energy: u0, 
                expended-energy: u0, 
                discipline-synergy: (list) 
            } 
            (map-get? athlete-energy { athlete: athlete })))
          (discipline-bonus (calculate-discipline-bonus program-disciplines)))
        
        (map-set athlete-energy
            { athlete: athlete }
            {
                total-energy: (+ 
                    (get total-energy current-energy) 
                    (* base-energy (+ u1 discipline-bonus))),
                expended-energy: (get expended-energy current-energy),
                discipline-synergy: (append-synergy 
                    (get discipline-synergy current-energy) 
                    discipline-bonus)
            })
        (ok base-energy)))

(define-private (calculate-discipline-bonus (disciplines (list 10 (string-ascii 20))))
    (fold 
        + 
        (map get-discipline-boost disciplines)
        u0))

(define-private (get-discipline-boost (discipline-type (string-ascii 20)))
    (default-to u0 
        (get booster-intensity 
            (map-get? discipline-boosters { discipline-type: discipline-type }))))

(define-private (append-synergy 
    (synergies (list 10 uint)) 
    (boost uint))
    (unwrap! 
        (as-max-len? 
            (if (is-none (index-of synergies boost))
                (append synergies boost)
                synergies) 
            u10) 
        synergies))

;; Read-Only Functions

(define-read-only (get-athlete-medals (athlete principal))
    (map-get? athlete-medals { athlete: athlete }))

(define-read-only (get-athlete-energy (athlete principal))
    (map-get? athlete-energy { athlete: athlete }))

(define-read-only (get-program-details (program-id uint))
    (map-get? workout-programs { program-id: program-id }))

(define-read-only (get-discipline-booster (discipline-type (string-ascii 20)))
    (map-get? discipline-boosters { discipline-type: discipline-type }))