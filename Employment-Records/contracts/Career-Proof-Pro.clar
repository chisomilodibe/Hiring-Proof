;; Decentralized Professional Credentials Verification System Contract
;; This smart contract provides a tamper-proof platform for managing and verifying
;; professional credentials including educational qualifications, employment records,
;; and certifications. Organizations can verify credentials that individuals add to
;; their blockchain-based profiles, creating a trustworthy system for recruitment
;; and background verification processes.

;; The wallet address that deployed this contract has administrative privileges
(define-constant contract-owner tx-sender)

;; Error codes returned when operations fail
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-RESOURCE-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-INPUT-DATA (err u104))
(define-constant ERR-CREDENTIAL-EXPIRED (err u105))
(define-constant ERR-MALFORMED-PARAMETER (err u106))

;; Sequential counters for generating unique credential identifiers
(define-data-var education-record-counter uint u0)
(define-data-var employment-record-counter uint u0)
(define-data-var certification-record-counter uint u0)

;; Storage for organizations authorized to verify credentials
(define-map authorized-organizations
  { organization-identifier: (string-ascii 64) }
  {
    organization-name: (string-ascii 100),
    organization-domain: (string-ascii 64),
    is-approved: bool,
    wallet-address: principal
  }
)

;; Storage for individual professional profiles
(define-map user-profiles
  { user-wallet: principal }
  {
    full-name: (string-ascii 100),
    email-address: (string-ascii 100),
    profile-metadata-uri: (optional (string-utf8 256)),
    created-at-timestamp: uint,
    updated-at-timestamp: uint
  }
)

;; Storage for educational credentials and their verification status
(define-map education-records
  { 
    record-owner: principal,
    record-identifier: (string-ascii 64)
  }
  {
    educational-institution-id: (string-ascii 64),
    degree-title: (string-ascii 100),
    field-of-study: (string-ascii 100),
    started-on: uint,
    completed-on: uint,
    is-verified: bool,
    verified-by-wallet: (optional principal),
    verified-at-timestamp: (optional uint),
    documentation-uri: (optional (string-utf8 256))
  }
)

;; Storage for employment history records and their verification status
(define-map employment-records
  { 
    record-owner: principal,
    record-identifier: (string-ascii 64)
  }
  {
    employer-organization-id: (string-ascii 64),
    job-title: (string-ascii 100),
    responsibilities-description: (string-utf8 500),
    employment-started-on: uint,
    employment-ended-on: (optional uint),
    is-verified: bool,
    verified-by-wallet: (optional principal),
    verified-at-timestamp: (optional uint),
    documentation-uri: (optional (string-utf8 256))
  }
)

;; Storage for professional certifications and their verification status
(define-map certification-records
  { 
    record-owner: principal,
    record-identifier: (string-ascii 64)
  }
  {
    certificate-name: (string-ascii 100),
    issuing-organization-id: (optional (string-ascii 64)),
    issued-on-date: uint,
    expires-on-date: (optional uint),
    is-verified: bool,
    verified-by-wallet: (optional principal),
    verified-at-timestamp: (optional uint),
    documentation-uri: (optional (string-utf8 256))
  }
)

;; Validates that an organization identifier meets length requirements
(define-private (validate-organization-id (org-id (string-ascii 64)))
  (and 
    (>= (len org-id) u1)
    (<= (len org-id) u64)
  )
)

;; Validates that a credential identifier meets length requirements
(define-private (validate-credential-id (cred-id (string-ascii 64)))
  (and 
    (>= (len cred-id) u1)
    (<= (len cred-id) u64)
  )
)

;; Confirms that the transaction sender is the contract owner
(define-private (sender-is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Confirms that the transaction sender is authorized for a specific organization
(define-private (sender-authorized-for-organization (org-id (string-ascii 64)))
  (if (validate-organization-id org-id)
    (match (map-get? authorized-organizations { organization-identifier: org-id })
      organization-data (is-eq tx-sender (get wallet-address organization-data))
      false
    )
    false
  )
)

;; Checks if sender can verify credentials for an organization
(define-private (sender-can-verify-for-organization (org-id (string-ascii 64)))
  (if (validate-organization-id org-id)
    (or (sender-is-contract-owner) (sender-authorized-for-organization org-id))
    false
  )
)

;; Checks if a user profile exists for the specified wallet
(define-private (user-has-profile (wallet-addr principal))
  (is-some (map-get? user-profiles { user-wallet: wallet-addr }))
)

;; Checks if an organization is registered in the system
(define-private (organization-is-registered (org-id (string-ascii 64)))
  (if (validate-organization-id org-id)
    (is-some (map-get? authorized-organizations { organization-identifier: org-id }))
    false
  )
)

;; Checks if a specific education record exists
(define-private (education-record-exists (wallet-addr principal) (cred-id (string-ascii 64)))
  (if (validate-credential-id cred-id)
    (is-some (map-get? education-records { record-owner: wallet-addr, record-identifier: cred-id }))
    false
  )
)

;; Checks if a specific employment record exists
(define-private (employment-record-exists (wallet-addr principal) (cred-id (string-ascii 64)))
  (if (validate-credential-id cred-id)
    (is-some (map-get? employment-records { record-owner: wallet-addr, record-identifier: cred-id }))
    false
  )
)

;; Checks if a specific certification record exists
(define-private (certification-record-exists (wallet-addr principal) (cred-id (string-ascii 64)))
  (if (validate-credential-id cred-id)
    (is-some (map-get? certification-records { record-owner: wallet-addr, record-identifier: cred-id }))
    false
  )
)

;; Registers a new organization that can issue credential verifications
(define-public (register-organization 
    (org-id (string-ascii 64)) 
    (org-name (string-ascii 100)) 
    (org-domain (string-ascii 64)))
  (begin
    (asserts! (validate-organization-id org-id) ERR-MALFORMED-PARAMETER)
    (asserts! (>= (len org-name) u1) ERR-MALFORMED-PARAMETER)
    (asserts! (>= (len org-domain) u1) ERR-MALFORMED-PARAMETER)
    
    (let ((organization-data {
          organization-name: org-name,
          organization-domain: org-domain,
          is-approved: false,
          wallet-address: tx-sender
        }))
      (if (organization-is-registered org-id)
        ERR-ALREADY-EXISTS
        (ok (map-set authorized-organizations { organization-identifier: org-id } organization-data))
      )
    )
  )
)

;; Approves an organization to verify credentials (admin only)
(define-public (approve-organization (org-id (string-ascii 64)))
  (begin
    (asserts! (validate-organization-id org-id) ERR-MALFORMED-PARAMETER)
    (asserts! (sender-is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    
    (match (map-get? authorized-organizations { organization-identifier: org-id })
      organization-data (ok (map-set authorized-organizations 
                { organization-identifier: org-id } 
                (merge organization-data { is-approved: true })))
      ERR-RESOURCE-NOT-FOUND
    )
  )
)

;; Updates organization information (authorized organization wallet only)
(define-public (update-organization-details 
    (org-id (string-ascii 64)) 
    (org-name (string-ascii 100)) 
    (org-domain (string-ascii 64)))
  (begin
    (asserts! (validate-organization-id org-id) ERR-MALFORMED-PARAMETER)
    (asserts! (>= (len org-name) u1) ERR-MALFORMED-PARAMETER)
    (asserts! (>= (len org-domain) u1) ERR-MALFORMED-PARAMETER)
    (asserts! (sender-authorized-for-organization org-id) ERR-INSUFFICIENT-PERMISSIONS)
    
    (match (map-get? authorized-organizations { organization-identifier: org-id })
      organization-data (ok (map-set authorized-organizations 
                { organization-identifier: org-id } 
                (merge organization-data { 
                  organization-name: org-name, 
                  organization-domain: org-domain 
                })))
      ERR-RESOURCE-NOT-FOUND
    )
  )
)

;; Creates or updates the professional profile for the calling user
(define-public (save-user-profile 
    (name (string-ascii 100)) 
    (email (string-ascii 100))
    (metadata-url (optional (string-utf8 256))))
  (begin
    (asserts! (>= (len name) u1) ERR-MALFORMED-PARAMETER)
    (asserts! (>= (len email) u3) ERR-MALFORMED-PARAMETER)
    
    (let ((current-block-time (default-to u0 (get-block-info? time (- block-height u1))))
          (profile-data {
           full-name: name,
           email-address: email,
           profile-metadata-uri: metadata-url,
           created-at-timestamp: current-block-time,
           updated-at-timestamp: current-block-time
         })
         (profile-already-exists (is-some (map-get? user-profiles { user-wallet: tx-sender }))))
      (if profile-already-exists
        (match (map-get? user-profiles { user-wallet: tx-sender })
          existing-profile 
          (ok (map-set user-profiles 
                { user-wallet: tx-sender } 
                (merge existing-profile { 
                  full-name: name, 
                  email-address: email, 
                  profile-metadata-uri: metadata-url,
                  updated-at-timestamp: current-block-time
                })))
          ERR-RESOURCE-NOT-FOUND
        )
        (ok (map-set user-profiles { user-wallet: tx-sender } profile-data))
      )
    )
  )
)

;; Adds an education credential to the caller's profile
(define-public (add-education-credential
    (institution-id (string-ascii 64))
    (degree (string-ascii 100))
    (major (string-ascii 100))
    (start-date uint)
    (end-date uint)
    (document-url (optional (string-utf8 256))))
  (begin
    (asserts! (validate-organization-id institution-id) ERR-MALFORMED-PARAMETER)
    (asserts! (>= (len degree) u1) ERR-MALFORMED-PARAMETER)
    (asserts! (>= (len major) u1) ERR-MALFORMED-PARAMETER)
    (asserts! (user-has-profile tx-sender) ERR-RESOURCE-NOT-FOUND)
    (asserts! (<= start-date end-date) ERR-INVALID-INPUT-DATA)
    
    (let ((next-id (var-get education-record-counter))
          (credential-id (unwrap-panic 
                          (as-max-len? 
                            (concat "EDU-" 
                                   (concat (unwrap-panic (as-max-len? institution-id u20)) 
                                           (concat "-" (unwrap-panic (as-max-len? degree u8)))))
                            u64)))
          (education-data {
            educational-institution-id: institution-id,
            degree-title: degree,
            field-of-study: major,
            started-on: start-date,
            completed-on: end-date,
            is-verified: false,
            verified-by-wallet: none,
            verified-at-timestamp: none,
            documentation-uri: document-url
          }))
      (var-set education-record-counter (+ next-id u1))
      (asserts! (validate-credential-id credential-id) ERR-MALFORMED-PARAMETER)
      
      (ok (map-set education-records 
            { record-owner: tx-sender, record-identifier: credential-id } 
            education-data))
    )
  )
)

;; Adds an employment credential to the caller's profile
(define-public (add-employment-credential
    (employer-id (string-ascii 64))
    (position (string-ascii 100))
    (description (string-utf8 500))
    (start-date uint)
    (end-date (optional uint))
    (document-url (optional (string-utf8 256))))
  (begin
    (asserts! (validate-organization-id employer-id) ERR-MALFORMED-PARAMETER)
    (asserts! (>= (len position) u1) ERR-MALFORMED-PARAMETER)
    (asserts! (>= (len description) u1) ERR-MALFORMED-PARAMETER)
    (asserts! (user-has-profile tx-sender) ERR-RESOURCE-NOT-FOUND)
    
    (match end-date
      end-timestamp (asserts! (<= start-date end-timestamp) ERR-INVALID-INPUT-DATA)
      true
    )
    
    (let ((next-id (var-get employment-record-counter))
          (credential-id (unwrap-panic 
                          (as-max-len? 
                            (concat "EMP-" 
                                   (concat (unwrap-panic (as-max-len? employer-id u20)) 
                                           (concat "-" (unwrap-panic (as-max-len? position u8)))))
                            u64)))
          (employment-data {
            employer-organization-id: employer-id,
            job-title: position,
            responsibilities-description: description,
            employment-started-on: start-date,
            employment-ended-on: end-date,
            is-verified: false,
            verified-by-wallet: none,
            verified-at-timestamp: none,
            documentation-uri: document-url
          }))
      (var-set employment-record-counter (+ next-id u1))
      (asserts! (validate-credential-id credential-id) ERR-MALFORMED-PARAMETER)
      
      (ok (map-set employment-records 
            { record-owner: tx-sender, record-identifier: credential-id } 
            employment-data))
    )
  )
)

;; Adds a professional certification to the caller's profile
(define-public (add-certification-credential
    (cert-name (string-ascii 100))
    (issuing-org (optional (string-ascii 64)))
    (issue-date uint)
    (expiry-date (optional uint))
    (document-url (optional (string-utf8 256))))
  (begin
    (asserts! (>= (len cert-name) u1) ERR-MALFORMED-PARAMETER)
    
    (match issuing-org
      org-id (begin
                  (asserts! (validate-organization-id org-id) ERR-MALFORMED-PARAMETER)
                  (asserts! (organization-is-registered org-id) ERR-RESOURCE-NOT-FOUND))
      true
    )
    
    (asserts! (user-has-profile tx-sender) ERR-RESOURCE-NOT-FOUND)
    
    (match expiry-date
      expiry-timestamp (asserts! (<= issue-date expiry-timestamp) ERR-INVALID-INPUT-DATA)
      true
    )
    
    (let ((next-id (var-get certification-record-counter))
          (org-part (match issuing-org
                          some-org (unwrap-panic (as-max-len? some-org u15))
                          "none"))
          (credential-id (unwrap-panic 
                          (as-max-len? 
                            (concat "SKILL-" 
                                   (concat org-part 
                                           (concat "-" (unwrap-panic (as-max-len? cert-name u15)))))
                            u64)))
          (certification-data {
            certificate-name: cert-name,
            issuing-organization-id: issuing-org,
            issued-on-date: issue-date,
            expires-on-date: expiry-date,
            is-verified: false,
            verified-by-wallet: none,
            verified-at-timestamp: none,
            documentation-uri: document-url
          }))
      (var-set certification-record-counter (+ next-id u1))
      (asserts! (validate-credential-id credential-id) ERR-MALFORMED-PARAMETER)
      
      (ok (map-set certification-records 
            { record-owner: tx-sender, record-identifier: credential-id } 
            certification-data))
    )
  )
)

;; Verifies an education credential (authorized organization only)
(define-public (verify-education-credential
    (credential-owner principal)
    (credential-id (string-ascii 64))
    (institution-id (string-ascii 64)))
  (begin
    (asserts! (validate-organization-id institution-id) ERR-MALFORMED-PARAMETER)
    (asserts! (validate-credential-id credential-id) ERR-MALFORMED-PARAMETER)
    (asserts! (sender-can-verify-for-organization institution-id) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (organization-has-approval institution-id) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (education-record-exists credential-owner credential-id) ERR-RESOURCE-NOT-FOUND)
    
    (match (map-get? education-records 
            { record-owner: credential-owner, record-identifier: credential-id })
      credential-data 
      (begin
        (asserts! (is-eq (get educational-institution-id credential-data) institution-id) ERR-INSUFFICIENT-PERMISSIONS)
        (ok (map-set education-records 
              { record-owner: credential-owner, record-identifier: credential-id } 
              (merge credential-data { 
                is-verified: true, 
                verified-by-wallet: (some tx-sender),
                verified-at-timestamp: (some (default-to u0 (get-block-info? time (- block-height u1))))
              })))
      )
      ERR-RESOURCE-NOT-FOUND
    )
  )
)

;; Verifies an employment credential (authorized organization only)
(define-public (verify-employment-credential
    (credential-owner principal)
    (credential-id (string-ascii 64))
    (employer-id (string-ascii 64)))
  (begin
    (asserts! (validate-organization-id employer-id) ERR-MALFORMED-PARAMETER)
    (asserts! (validate-credential-id credential-id) ERR-MALFORMED-PARAMETER)
    (asserts! (sender-can-verify-for-organization employer-id) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (organization-has-approval employer-id) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (employment-record-exists credential-owner credential-id) ERR-RESOURCE-NOT-FOUND)
    
    (match (map-get? employment-records 
            { record-owner: credential-owner, record-identifier: credential-id })
      credential-data 
      (begin
        (asserts! (is-eq (get employer-organization-id credential-data) employer-id) ERR-INSUFFICIENT-PERMISSIONS)
        (ok (map-set employment-records 
              { record-owner: credential-owner, record-identifier: credential-id } 
              (merge credential-data { 
                is-verified: true, 
                verified-by-wallet: (some tx-sender),
                verified-at-timestamp: (some (default-to u0 (get-block-info? time (- block-height u1))))
              })))
      )
      ERR-RESOURCE-NOT-FOUND
    )
  )
)

;; Verifies a certification credential (authorized organization only)
(define-public (verify-certification-credential
    (credential-owner principal)
    (credential-id (string-ascii 64))
    (certifying-org-id (string-ascii 64)))
  (begin
    (asserts! (validate-organization-id certifying-org-id) ERR-MALFORMED-PARAMETER)
    (asserts! (validate-credential-id credential-id) ERR-MALFORMED-PARAMETER)
    (asserts! (sender-can-verify-for-organization certifying-org-id) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (organization-has-approval certifying-org-id) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (certification-record-exists credential-owner credential-id) ERR-RESOURCE-NOT-FOUND)
    
    (match (map-get? certification-records 
            { record-owner: credential-owner, record-identifier: credential-id })
      credential-data 
      (begin
        (match (get issuing-organization-id credential-data)
          org-id (asserts! (is-eq org-id certifying-org-id) ERR-INSUFFICIENT-PERMISSIONS)
          true
        )
        
        (match (get expires-on-date credential-data)
          expiry-timestamp (asserts! (> expiry-timestamp (default-to u0 (get-block-info? time (- block-height u1)))) ERR-CREDENTIAL-EXPIRED)
          true
        )
        
        (ok (map-set certification-records 
              { record-owner: credential-owner, record-identifier: credential-id } 
              (merge credential-data { 
                is-verified: true, 
                verified-by-wallet: (some tx-sender),
                verified-at-timestamp: (some (default-to u0 (get-block-info? time (- block-height u1))))
              })))
      )
      ERR-RESOURCE-NOT-FOUND
    )
  )
)

;; Revokes verification from an education credential
(define-public (revoke-education-verification
    (credential-owner principal)
    (credential-id (string-ascii 64))
    (institution-id (string-ascii 64)))
  (begin
    (asserts! (validate-organization-id institution-id) ERR-MALFORMED-PARAMETER)
    (asserts! (validate-credential-id credential-id) ERR-MALFORMED-PARAMETER)
    (asserts! (or (sender-is-contract-owner) (sender-authorized-for-organization institution-id)) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (education-record-exists credential-owner credential-id) ERR-RESOURCE-NOT-FOUND)
    
    (match (map-get? education-records 
            { record-owner: credential-owner, record-identifier: credential-id })
      credential-data 
      (begin
        (asserts! (is-eq (get educational-institution-id credential-data) institution-id) ERR-INSUFFICIENT-PERMISSIONS)
        (asserts! (get is-verified credential-data) ERR-INVALID-INPUT-DATA)
        (ok (map-set education-records 
              { record-owner: credential-owner, record-identifier: credential-id } 
              (merge credential-data { 
                is-verified: false, 
                verified-by-wallet: none,
                verified-at-timestamp: none 
              })))
      )
      ERR-RESOURCE-NOT-FOUND
    )
  )
)

;; Revokes verification from an employment credential
(define-public (revoke-employment-verification
    (credential-owner principal)
    (credential-id (string-ascii 64))
    (employer-id (string-ascii 64)))
  (begin
    (asserts! (validate-organization-id employer-id) ERR-MALFORMED-PARAMETER)
    (asserts! (validate-credential-id credential-id) ERR-MALFORMED-PARAMETER)
    (asserts! (or (sender-is-contract-owner) (sender-authorized-for-organization employer-id)) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (employment-record-exists credential-owner credential-id) ERR-RESOURCE-NOT-FOUND)
    
    (match (map-get? employment-records 
            { record-owner: credential-owner, record-identifier: credential-id })
      credential-data 
      (begin
        (asserts! (is-eq (get employer-organization-id credential-data) employer-id) ERR-INSUFFICIENT-PERMISSIONS)
        (asserts! (get is-verified credential-data) ERR-INVALID-INPUT-DATA)
        (ok (map-set employment-records 
              { record-owner: credential-owner, record-identifier: credential-id } 
              (merge credential-data { 
                is-verified: false, 
                verified-by-wallet: none,
                verified-at-timestamp: none 
              })))
      )
      ERR-RESOURCE-NOT-FOUND
    )
  )
)

;; Revokes verification from a certification credential
(define-public (revoke-certification-verification
    (credential-owner principal)
    (credential-id (string-ascii 64))
    (certifying-org-id (string-ascii 64)))
  (begin
    (asserts! (validate-organization-id certifying-org-id) ERR-MALFORMED-PARAMETER)
    (asserts! (validate-credential-id credential-id) ERR-MALFORMED-PARAMETER)
    (asserts! (or (sender-is-contract-owner) (sender-authorized-for-organization certifying-org-id)) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (certification-record-exists credential-owner credential-id) ERR-RESOURCE-NOT-FOUND)
    
    (match (map-get? certification-records 
            { record-owner: credential-owner, record-identifier: credential-id })
      credential-data 
      (begin
        (match (get issuing-organization-id credential-data)
          org-id (asserts! (is-eq org-id certifying-org-id) ERR-INSUFFICIENT-PERMISSIONS)
          true
        )
        (asserts! (get is-verified credential-data) ERR-INVALID-INPUT-DATA)
        (ok (map-set certification-records 
              { record-owner: credential-owner, record-identifier: credential-id } 
              (merge credential-data { 
                is-verified: false, 
                verified-by-wallet: none,
                verified-at-timestamp: none 
              })))
      )
      ERR-RESOURCE-NOT-FOUND
    )
  )
)

;; Retrieves a user's complete profile information
(define-read-only (get-user-profile (wallet-addr principal))
  (map-get? user-profiles { user-wallet: wallet-addr })
)

;; Retrieves complete details about an organization
(define-read-only (get-organization-info (org-id (string-ascii 64)))
  (if (validate-organization-id org-id)
    (map-get? authorized-organizations { organization-identifier: org-id })
    none
  )
)

;; Retrieves complete details of an education credential
(define-read-only (get-education-credential (credential-owner principal) (credential-id (string-ascii 64)))
  (if (validate-credential-id credential-id)
    (map-get? education-records { record-owner: credential-owner, record-identifier: credential-id })
    none
  )
)

;; Retrieves complete details of an employment credential
(define-read-only (get-employment-credential (credential-owner principal) (credential-id (string-ascii 64)))
  (if (validate-credential-id credential-id)
    (map-get? employment-records { record-owner: credential-owner, record-identifier: credential-id })
    none
  )
)

;; Retrieves complete details of a certification credential
(define-read-only (get-certification-credential (credential-owner principal) (credential-id (string-ascii 64)))
  (if (validate-credential-id credential-id)
    (map-get? certification-records { record-owner: credential-owner, record-identifier: credential-id })
    none
  )
)

;; Checks if an education credential has been verified
(define-read-only (education-is-verified (credential-owner principal) (credential-id (string-ascii 64)))
  (if (validate-credential-id credential-id)
    (match (map-get? education-records { record-owner: credential-owner, record-identifier: credential-id })
      credential-data (get is-verified credential-data)
      false
    )
    false
  )
)

;; Checks if an employment credential has been verified
(define-read-only (employment-is-verified (credential-owner principal) (credential-id (string-ascii 64)))
  (if (validate-credential-id credential-id)
    (match (map-get? employment-records { record-owner: credential-owner, record-identifier: credential-id })
      credential-data (get is-verified credential-data)
      false
    )
    false
  )
)

;; Checks if a certification is verified and not expired
(define-read-only (certification-is-valid (credential-owner principal) (credential-id (string-ascii 64)))
  (if (validate-credential-id credential-id)
    (match (map-get? certification-records { record-owner: credential-owner, record-identifier: credential-id })
      credential-data 
      (and 
        (get is-verified credential-data)
        (match (get expires-on-date credential-data)
          expiry-timestamp (> expiry-timestamp (default-to u0 (get-block-info? time (- block-height u1))))
          true
        )
      )
      false
    )
    false
  )
)

;; Checks if an organization has been approved to verify credentials
(define-read-only (organization-has-approval (org-id (string-ascii 64)))
  (if (validate-organization-id org-id)
    (match (map-get? authorized-organizations { organization-identifier: org-id })
      organization-data (get is-approved organization-data)
      false
    )
    false
  )
)