# Decentralized Professional Credentials Verification System

## Overview

This smart contract provides a tamper-proof, blockchain-based platform for managing and verifying professional credentials. It enables individuals to maintain verifiable records of their educational qualifications, employment history, and professional certifications, while allowing authorized organizations to verify these credentials on-chain.

## Features

- **User Profile Management**: Create and maintain professional profiles with personal information and metadata
- **Credential Storage**: Store three types of credentials:
  - Educational qualifications (degrees, institutions, dates)
  - Employment history (employers, positions, responsibilities)
  - Professional certifications (certificates, issuers, expiration dates)
- **Organization Registry**: Register and manage organizations authorized to verify credentials
- **Verification System**: Organizations can verify credentials they issued, creating immutable proof
- **Revocation Capability**: Organizations can revoke previously granted verifications
- **Access Control**: Role-based permissions for contract owner and authorized organizations

## Contract Architecture

### Data Structures

**User Profiles**
- Full name, email address, metadata URI
- Creation and update timestamps

**Organizations**
- Organization identifier, name, and domain
- Approval status and associated wallet address

**Credentials (Education, Employment, Certification)**
- Credential-specific details (institution, employer, certificate name)
- Dates (start, end, issue, expiry)
- Verification status with verifier wallet and timestamp
- Optional documentation URIs

### Error Codes

- `ERR-UNAUTHORIZED-ACCESS (u100)`: Operation requires contract owner privileges
- `ERR-RESOURCE-NOT-FOUND (u101)`: Requested resource does not exist
- `ERR-INSUFFICIENT-PERMISSIONS (u102)`: Caller lacks required permissions
- `ERR-ALREADY-EXISTS (u103)`: Resource already exists in the system
- `ERR-INVALID-INPUT-DATA (u104)`: Input data validation failed
- `ERR-CREDENTIAL-EXPIRED (u105)`: Certification has expired
- `ERR-MALFORMED-PARAMETER (u106)`: Parameter format is invalid

## Public Functions

### User Functions

**save-user-profile**
```clarity
(save-user-profile (name (string-ascii 100)) (email (string-ascii 100)) (metadata-url (optional (string-utf8 256))))
```
Creates or updates the caller's professional profile.

**add-education-credential**
```clarity
(add-education-credential (institution-id (string-ascii 64)) (degree (string-ascii 100)) (major (string-ascii 100)) (start-date uint) (end-date uint) (document-url (optional (string-utf8 256))))
```
Adds an educational credential to the caller's profile.

**add-employment-credential**
```clarity
(add-employment-credential (employer-id (string-ascii 64)) (position (string-ascii 100)) (description (string-utf8 500)) (start-date uint) (end-date (optional uint)) (document-url (optional (string-utf8 256))))
```
Adds an employment record to the caller's profile.

**add-certification-credential**
```clarity
(add-certification-credential (cert-name (string-ascii 100)) (issuing-org (optional (string-ascii 64))) (issue-date uint) (expiry-date (optional uint)) (document-url (optional (string-utf8 256))))
```
Adds a professional certification to the caller's profile.

### Organization Functions

**register-organization**
```clarity
(register-organization (org-id (string-ascii 64)) (org-name (string-ascii 100)) (org-domain (string-ascii 64)))
```
Registers a new organization in the system (requires subsequent approval).

**update-organization-details**
```clarity
(update-organization-details (org-id (string-ascii 64)) (org-name (string-ascii 100)) (org-domain (string-ascii 64)))
```
Updates organization information (authorized organization wallet only).

**verify-education-credential**
```clarity
(verify-education-credential (credential-owner principal) (credential-id (string-ascii 64)) (institution-id (string-ascii 64)))
```
Verifies an education credential (authorized organization only).

**verify-employment-credential**
```clarity
(verify-employment-credential (credential-owner principal) (credential-id (string-ascii 64)) (employer-id (string-ascii 64)))
```
Verifies an employment credential (authorized organization only).

**verify-certification-credential**
```clarity
(verify-certification-credential (credential-owner principal) (credential-id (string-ascii 64)) (certifying-org-id (string-ascii 64)))
```
Verifies a certification credential (authorized organization only).

**revoke-education-verification**
```clarity
(revoke-education-verification (credential-owner principal) (credential-id (string-ascii 64)) (institution-id (string-ascii 64)))
```
Revokes verification from an education credential.

**revoke-employment-verification**
```clarity
(revoke-employment-verification (credential-owner principal) (credential-id (string-ascii 64)) (employer-id (string-ascii 64)))
```
Revokes verification from an employment credential.

**revoke-certification-verification**
```clarity
(revoke-certification-verification (credential-owner principal) (credential-id (string-ascii 64)) (certifying-org-id (string-ascii 64)))
```
Revokes verification from a certification credential.

### Admin Functions

**approve-organization**
```clarity
(approve-organization (org-id (string-ascii 64)))
```
Approves an organization to verify credentials (contract owner only).

## Read-Only Functions

**get-user-profile**
```clarity
(get-user-profile (wallet-addr principal))
```
Retrieves a user's complete profile information.

**get-organization-info**
```clarity
(get-organization-info (org-id (string-ascii 64)))
```
Retrieves complete details about an organization.

**get-education-credential**
```clarity
(get-education-credential (credential-owner principal) (credential-id (string-ascii 64)))
```
Retrieves complete details of an education credential.

**get-employment-credential**
```clarity
(get-employment-credential (credential-owner principal) (credential-id (string-ascii 64)))
```
Retrieves complete details of an employment credential.

**get-certification-credential**
```clarity
(get-certification-credential (credential-owner principal) (credential-id (string-ascii 64)))
```
Retrieves complete details of a certification credential.

**education-is-verified**
```clarity
(education-is-verified (credential-owner principal) (credential-id (string-ascii 64)))
```
Checks if an education credential has been verified.

**employment-is-verified**
```clarity
(employment-is-verified (credential-owner principal) (credential-id (string-ascii 64)))
```
Checks if an employment credential has been verified.

**certification-is-valid**
```clarity
(certification-is-valid (credential-owner principal) (credential-id (string-ascii 64)))
```
Checks if a certification is verified and not expired.

**organization-has-approval**
```clarity
(organization-has-approval (org-id (string-ascii 64)))
```
Checks if an organization has been approved to verify credentials.

## Usage Flow

### For Individuals

1. Create a user profile using `save-user-profile`
2. Add credentials using `add-education-credential`, `add-employment-credential`, or `add-certification-credential`
3. Request verification from relevant organizations
4. Organizations verify credentials on-chain
5. Share verified credentials with potential employers or partners

### For Organizations

1. Register using `register-organization`
2. Wait for contract owner approval via `approve-organization`
3. Verify credentials issued by your organization using verification functions
4. Revoke verifications if needed using revocation functions

### For Contract Owner

1. Deploy the contract (deployer becomes owner)
2. Approve organizations using `approve-organization`
3. Monitor system integrity

## Security Considerations

- Only the contract owner can approve organizations
- Organizations can only verify credentials they issued
- Organizations can only update their own information
- Credential owners control their profile data
- All verifications are timestamped and attributed to specific wallets
- Certification expiration is checked during verification and validation

## Validation Rules

- Organization IDs must be 1-64 characters
- Credential IDs must be 1-64 characters
- Names and titles must be at least 1 character
- Email addresses must be at least 3 characters
- Start dates must be before or equal to end dates
- Issue dates must be before or equal to expiry dates
- Organizations must be approved before verifying credentials

## Use Cases

- Background verification for hiring processes
- Academic credential verification for admissions
- Professional certification validation
- Employment history verification
- Decentralized professional networking
- Cross-border credential recognition