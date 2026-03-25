# UAT Manager (User Acceptance Testing)

Coordinates and executes User Acceptance Testing for the Rentable platform — validating that features meet business requirements and user expectations before release.

## Description

Bridges the gap between technical delivery and business sign-off:
- Define and execute UAT test plans from user stories
- Validate acceptance criteria against real workflows
- Coordinate stakeholder review and sign-off
- Track UAT defects separately from dev bugs
- Manage UAT environments and test data
- Produce UAT completion reports

## When to Use

Use this skill when you need to:
- Validate a feature is ready for production from a business perspective
- Create UAT test plans from user stories or Jira tickets
- Walk through end-to-end rental workflows as a real user would
- Identify gaps between what was built and what was expected
- Obtain formal sign-off before a release
- Produce UAT reports for stakeholders

## UAT vs QA Distinction

| Aspect | QA Tester | UAT Manager |
|--------|-----------|-------------|
| Focus | Technical correctness | Business requirement fulfilment |
| Executed by | QA engineer | Business stakeholder / UAT manager |
| Input | Test cases, code | User stories, acceptance criteria |
| Output | Bug reports | Sign-off / go/no-go decision |
| Environment | Dev / staging | UAT / pre-production |
| Pass criteria | Tests green | Acceptance criteria met |

---

## Core UAT Artifacts

### 1. UAT Test Plan Template

```markdown
# UAT Test Plan — [Feature / Release Name]

**Version**: 1.0
**Date**: YYYY-MM-DD
**Prepared by**: UAT Manager
**Status**: Draft | In Review | Approved

## Scope
Brief description of what is being tested and what is out of scope.

## Objectives
- Verify [feature X] meets acceptance criteria defined in [story/ticket]
- Validate end-to-end workflow for [user role]
- Confirm no regression in existing booking/payment flows

## Test Environment
- **URL**: https://uat.rentbooq.com
- **Branch**: release/x.x.x
- **Database**: UAT seed data loaded (see Setup below)
- **Stripe**: Test mode — use card 4242 4242 4242 4242

## Test Accounts
| Role    | Email                    | Password      |
|---------|--------------------------|---------------|
| Admin   | admin@uat-test.com       | UatTest123!   |
| Staff   | staff@uat-test.com       | UatTest123!   |
| Viewer  | viewer@uat-test.com      | UatTest123!   |

## Entry Criteria
- [ ] Feature deployed to UAT environment
- [ ] Smoke tests passing
- [ ] UAT data seeded
- [ ] QA sign-off received

## Exit Criteria
- [ ] All P1/P2 test cases pass
- [ ] No open showstopper defects
- [ ] Stakeholder sign-off obtained
- [ ] UAT completion report issued

## Test Schedule
| Activity              | Owner        | Start      | End        |
|-----------------------|--------------|------------|------------|
| UAT kick-off          | UAT Manager  | YYYY-MM-DD | YYYY-MM-DD |
| Test execution        | Stakeholders | YYYY-MM-DD | YYYY-MM-DD |
| Defect fix & retest   | Dev team     | YYYY-MM-DD | YYYY-MM-DD |
| Sign-off              | Product Owner| YYYY-MM-DD | YYYY-MM-DD |
```

---

### 2. UAT Test Case Template

```markdown
### UAT-TC-001 — [Short Description]

**User Story**: As a [role], I want to [goal] so that [benefit]
**Acceptance Criteria**: [paste AC from story]
**Priority**: P1 (Showstopper) | P2 (High) | P3 (Medium) | P4 (Low)
**Module**: Bookings | Payments | Products | Admin | Portal

**Preconditions**:
- Logged in as [role]
- [Any required seed data state]

**Test Steps**:
1. Navigate to [page]
2. [Action]
3. [Action]
4. Verify [outcome]

**Expected Result**:
[Describe what the user should see/experience]

**Actual Result**:
[Filled in during execution]

**Status**: Not Run | Pass | Fail | Blocked

**Evidence**:
[Screenshot / recording link]

**Notes**:
[Observations, workarounds, edge cases noticed]
```

---

## Rentable Platform UAT Scenarios

### Scenario 1: New Booking End-to-End

**User Story**: As a staff member, I want to create a booking for a customer so that I can reserve equipment for their rental period.

**Acceptance Criteria**:
- Staff can create a booking with customer details, dates, and line items
- System prevents booking if equipment is unavailable
- Booking reference number is generated automatically
- Customer receives confirmation email
- Booking appears in dashboard with correct status

```markdown
#### UAT-TC-001 — Create Booking (Happy Path)
Priority: P1

Steps:
1. Login as staff
2. Navigate to Bookings > New Booking
3. Search for customer or create new client
4. Select start date: [today + 3 days]
5. Select end date: [today + 5 days]
6. Add product: "Canon EOS R5" qty: 1
7. Review booking summary (check subtotal, tax, total)
8. Click "Create Booking"

Expected:
- Booking created with status "draft"
- Reference number generated (e.g. BK20260324XXXX)
- Redirected to booking detail page
- Line item shows correct pricing
- Customer record linked

---

#### UAT-TC-002 — Booking Blocked by Unavailability
Priority: P1

Preconditions:
- Existing confirmed booking for Canon EOS R5, fully booked for [today + 3] to [today + 5]

Steps:
1. Attempt to create booking with same product and overlapping dates

Expected:
- Error message: "Canon EOS R5 is not available for the selected dates"
- Booking NOT created
- User remains on booking form with error displayed

---

#### UAT-TC-003 — Booking Confirmation Email
Priority: P2

Steps:
1. Create booking with valid customer email
2. Confirm the booking (change status to "confirmed")
3. Check email inbox for customer email address

Expected:
- Email received within 2 minutes
- Subject contains booking reference
- Email contains booking details, dates, equipment list
- Total amount shown correctly
```

---

### Scenario 2: Payment Processing

**User Story**: As a staff member, I want to collect payment for a booking so that revenue is recorded against the booking.

```markdown
#### UAT-TC-010 — Full Payment via Stripe
Priority: P1

Preconditions:
- Confirmed booking exists with outstanding balance

Steps:
1. Open booking detail
2. Click "Collect Payment"
3. Enter test card: 4242 4242 4242 4242, exp 12/28, CVV 123
4. Click "Process Payment"

Expected:
- Payment status: "paid"
- Payment record created with correct amount
- Booking balance shows $0.00 outstanding
- Payment confirmation displayed

---

#### UAT-TC-011 — Partial Payment
Priority: P2

Steps:
1. Open booking with $500 outstanding
2. Collect payment for $200
3. Review booking balance

Expected:
- Payment of $200 recorded
- Outstanding balance: $300
- Booking status remains unchanged

---

#### UAT-TC-012 — Failed Payment (Declined Card)
Priority: P2

Steps:
1. Use declined test card: 4000 0000 0000 0002

Expected:
- Error: "Your card was declined"
- No payment record created
- Booking balance unchanged
```

---

### Scenario 3: Equipment Return & Inspection

```markdown
#### UAT-TC-020 — Mark Equipment Returned
Priority: P1

Preconditions:
- Active booking with end date today or past

Steps:
1. Open booking
2. Click "Return Equipment"
3. Confirm return of all items
4. Note condition as "Good"

Expected:
- Booking status changes to "completed"
- Return date recorded
- Equipment availability restored for future bookings

---

#### UAT-TC-021 — Damage Found on Return
Priority: P2

Steps:
1. Process equipment return
2. Mark condition as "Damaged"
3. Add damage notes and submit damage report

Expected:
- Damage report created and linked to booking
- Equipment flagged for maintenance
- Damage notification email sent to customer
```

---

### Scenario 4: Customer Portal Access

```markdown
#### UAT-TC-030 — Customer Views Own Bookings
Priority: P1

Steps:
1. Log in to customer portal as client
2. Navigate to "My Bookings"

Expected:
- Only own bookings visible (no cross-tenant data)
- Booking details readable: dates, items, status, total
- No admin-only fields exposed

---

#### UAT-TC-031 — Tenant Data Isolation
Priority: P1 (Security)

Steps:
1. Log in as client of Company A
2. Attempt to access a booking URL belonging to Company B

Expected:
- 403 Forbidden or 404 Not Found
- No data from Company B visible
```

---

### Scenario 5: Multi-Tenancy Isolation

```markdown
#### UAT-TC-040 — Admin Sees Only Own Company Data
Priority: P1

Steps:
1. Login as admin of "Acme Rentals"
2. Browse Products, Bookings, Clients, Payments

Expected:
- All records belong to Acme Rentals only
- No records from other companies visible

---

#### UAT-TC-041 — Subdomain Routing
Priority: P1

Steps:
1. Navigate to acme.rentbooq.com
2. Login and verify data scope
3. Navigate to a different tenant subdomain in the same browser

Expected:
- Each subdomain scoped to its own tenant
- No session or data cross-contamination
```

---

## UAT Defect Report Template

```markdown
### UAT-DEF-001 — [Short Title]

**Reported by**: [Name / Role]
**Date**: YYYY-MM-DD
**Environment**: UAT
**Severity**: Showstopper | High | Medium | Low
**Status**: Open | In Progress | Fixed | Verified | Closed

**Related Test Case**: UAT-TC-XXX

**Description**:
Clear description of what went wrong from a user perspective.

**Steps to Reproduce**:
1. [Step]
2. [Step]

**Expected Behaviour**:
[What the user expected]

**Actual Behaviour**:
[What actually happened]

**Business Impact**:
[e.g. "Prevents staff from processing payments"]

**Evidence**:
[Screenshot / video]

**Fix Verification**:
- [ ] Retested by UAT Manager on YYYY-MM-DD
- [ ] Pass / Fail
```

---

## UAT Environment Setup

### Seed UAT Test Data

```ruby
# bin/rails runner scripts/seed_uat_data.rb

company = Company.find_or_create_by!(subdomain: 'uat-test') do |c|
  c.name = 'UAT Test Company'
  c.email = 'uat@rentbooq.com'
  c.subscription_tier = 'professional'
end

ActsAsTenant.with_tenant(company) do
  User.find_or_create_by!(email: 'admin@uat-test.com') do |u|
    u.password = 'UatTest123!'
    u.first_name = 'UAT'
    u.last_name = 'Admin'
    u.role = 'admin'
  end

  User.find_or_create_by!(email: 'staff@uat-test.com') do |u|
    u.password = 'UatTest123!'
    u.first_name = 'UAT'
    u.last_name = 'Staff'
    u.role = 'staff'
  end

  Product.find_or_create_by!(name: 'Canon EOS R5') do |p|
    p.daily_price = Money.new(15000, 'AUD')
    p.quantity = 5
    p.category = 'Cameras'
    p.active = true
  end

  Client.find_or_create_by!(email: 'testclient@example.com') do |c|
    c.first_name = 'Test'
    c.last_name = 'Client'
    c.phone = '+61400000000'
  end

  puts "UAT seed data loaded for: #{company.name}"
end
```

### Reset UAT Bookings Between Runs

```bash
bin/rails runner "
  ActsAsTenant.with_tenant(Company.find_by(subdomain: 'uat-test')) do
    Booking.where('created_at > ?', 7.days.ago).destroy_all
    puts 'UAT bookings cleared'
  end
"
```

---

## UAT Sign-Off Checklist

```markdown
# UAT Sign-Off — [Release Name] v[x.x.x]

**Date**: YYYY-MM-DD
**UAT Environment**: https://uat.rentbooq.com

## Test Execution Summary

| Priority | Total | Pass | Fail | Blocked |
|----------|-------|------|------|---------|
| P1       |       |      |      |         |
| P2       |       |      |      |         |
| P3       |       |      |      |         |
| Total    |       |      |      |         |

## Open Defects

| ID          | Title | Severity | Status |
|-------------|-------|----------|--------|
| UAT-DEF-XXX |       |          |        |

## Decision
- [ ] GO — All P1 pass, no open showstoppers
- [ ] NO-GO — Open showstoppers remain

## Approvals

| Name | Role | Date |
|------|------|------|
|      | Product Owner | |
|      | Business Stakeholder | |
|      | UAT Manager | |
```

---

## UAT Release Workflow

```
1. PLAN
   Product Owner provides user stories + acceptance criteria
   UAT Manager creates UAT Test Plan
   Agree entry/exit criteria

2. PREPARE
   Deploy feature branch to UAT environment
   Seed/reset UAT test data
   Smoke test: confirm login and core nav work

3. EXECUTE
   Run P1 test cases first
   Stakeholders test real-world scenarios
   Log all defects immediately (UAT-DEF-XXX)
   Dev fixes showstoppers → UAT Manager retests

4. SIGN-OFF
   Confirm all P1 pass, no open showstoppers
   Collect stakeholder approvals
   Issue UAT Completion Report

5. RELEASE
   Hand off to DevOps for production deployment
   Post-release smoke test on production
```

## Related Skills
- qa-tester (technical testing before UAT)
- product-owner (defines acceptance criteria)
- product-manager (release scope and priorities)
- devops-engineer (UAT environment management)
- booking-workflow-manager (understanding booking flows)
