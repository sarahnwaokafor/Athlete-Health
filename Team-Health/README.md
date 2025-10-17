# Sports Injury Management System

## Overview

A blockchain-based platform built on Stacks for tracking athlete health records, managing injury documentation, coordinating medical clearances, and generating performance analytics for sports organizations. This smart contract ensures transparent, immutable records of athlete health data while facilitating efficient communication between athletes, medical staff, and team management.

## Features

### Core Functionality

- **Athlete Profile Management**: Register and maintain comprehensive athlete profiles including personal information, sport, team, and medical clearance status
- **Injury Documentation**: Record detailed injury incidents with type, severity, body part, and recovery information
- **Medical Clearances**: Authorized medical staff can issue clearances for injuries with recovery time and medical notes
- **Risk Assessment**: Calculate athlete risk scores based on injury history and active injury count
- **Analytics & Reporting**: Generate team-level, sport-specific, and system-wide injury statistics

### Access Control

- **Contract Owner**: System initialization, medical staff authorization, batch updates, emergency clearances
- **Medical Staff**: Issue injury clearances, perform team risk assessments, generate system reports
- **Athletes**: Register profiles, update personal information, report injuries
- **Public Read Access**: View athlete profiles, injury records, statistics, and reports

## Data Structures

### Athlete Profiles

Contains personal and medical information including:
- Full name, sport, team, position, birth date
- Medical clearance status
- Total injuries, active injuries, last injury date
- Registration metadata

### Injury Records

Comprehensive injury documentation including:
- Athlete ID, injury type, body part affected
- Severity level (1-10 scale)
- Occurrence date and description
- Clearance status and medical notes
- Recovery time information

### Medical Staff Registry

Authorized healthcare professionals with:
- Name, credentials, specialty
- Authorization metadata
- Clearance issuance count
- Active status

### Team Metrics

Aggregated health statistics per team:
- Total athletes and injuries
- Active vs cleared injuries
- High-risk athlete count
- Last update timestamp

### Analytics Data

- Sport-specific injury patterns by body part
- Injury type occurrence statistics
- Monthly aggregated reports
- System-wide statistics

## Key Functions

### Initialization

```clarity
(init-system)
```
Initializes the system. Must be called by contract owner before use.

### Medical Staff Management

```clarity
(add-medical-staff staff-principal name credentials specialty)
(remove-medical-staff staff-principal)
```
Register or deactivate authorized medical professionals.

### Athlete Management

```clarity
(register-athlete full-name sport team position birth-date)
(update-athlete full-name sport team position)
```
Create and update athlete profiles.

### Injury Management

```clarity
(report-injury athlete-id injury-type body-part severity occurred-at description needs-treatment)
(clear-injury injury-id recovery-time medical-notes)
```
Report new injuries and issue medical clearances.

### Reporting & Analytics

```clarity
(get-team-report team-name)
(get-system-report)
(assess-team-risk team-name)
```
Generate comprehensive reports and risk assessments.

### Data Retrieval

```clarity
(get-athlete athlete-id)
(get-athlete-by-wallet wallet)
(get-injury injury-id)
(get-risk-score athlete-id)
(is-athlete-cleared athlete-id)
(get-team-metrics team-name)
(get-sport-stats sport body-part)
(get-monthly-report year month)
```
Query athlete profiles, injuries, statistics, and reports.

## Error Codes

- **u100**: ERR-OWNER-ONLY - Action requires contract owner privileges
- **u101**: ERR-NOT-FOUND - Requested resource does not exist
- **u102**: ERR-ALREADY-EXISTS - Resource already registered
- **u103**: ERR-UNAUTHORIZED - Insufficient permissions for action
- **u104**: ERR-INVALID-DATA - Invalid input parameters
- **u105**: ERR-CLEARANCE-REQUIRED - Medical clearance needed
- **u106**: ERR-INVALID-SEVERITY - Severity must be between 1-10
- **u107**: ERR-FUTURE-DATE - Date cannot be in the future
- **u108**: ERR-NOT-CLEARED - Athlete not medically cleared

## Severity Levels

Standardized injury classification:
- **Minor**: 1
- **Moderate**: 5
- **Severe**: 8
- **Critical**: 10

## Risk Calculation

Athlete risk score formula:
```
Risk Score = (Total Injuries × 10) + (Active Injuries × 25)
```

Higher scores indicate increased injury risk requiring closer monitoring.

## Rate Calculations

- **Injury Rate**: (Total Injuries / Total Athletes) × 100
- **Clearance Rate**: (Cleared Injuries / Total Injuries) × 100
- **High-Risk Rate**: (High-Risk Athletes / Total Athletes) × 100

## Time Conversions

Block-based time calculations:
- 144 blocks per day
- 4,380 blocks per month
- 52,560 blocks per year
- Base year: 2024

## Usage Examples

### Register a New Athlete

```clarity
(register-athlete 
  "John Smith" 
  "Basketball" 
  "Lakers" 
  "Point Guard" 
  u123456)
```

### Report an Injury

```clarity
(report-injury 
  u1 
  "Sprained Ankle" 
  "Ankle" 
  u5 
  u234567 
  "Occurred during practice scrimmage" 
  true)
```

### Issue Medical Clearance

```clarity
(clear-injury 
  u1 
  u2880 
  "Patient completed physical therapy and passed all movement tests. Cleared for full contact practice.")
```

### Generate Team Report

```clarity
(get-team-report "Lakers")
```

## Security Considerations

- All sensitive operations require proper authorization
- Input validation prevents malformed data entry
- Medical clearances can only be issued by authorized staff
- Emergency clearance override available for contract owner
- Immutable audit trail of all injuries and clearances

## Best Practices

1. Initialize the system immediately after deployment
2. Register medical staff before allowing injury clearances
3. Validate athlete profiles are complete before injury reporting
4. Regularly generate reports for team health monitoring
5. Perform risk assessments before major competitions
6. Maintain accurate medical notes for legal compliance

## Limitations

- String length restrictions for data fields
- Medical staff must be pre-authorized by contract owner
- Block height used for time calculations may vary
- No built-in data migration functionality
- Statistics updated incrementally, not retroactively