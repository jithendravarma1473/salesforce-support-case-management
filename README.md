# TechAssist Support – Salesforce Case Management App

A customer-support case management solution built on Salesforce Service Cloud features, using declarative tools (record types, queues, assignment and auto-response rules, Flows, validation rules, reports and dashboards) plus Apex where configuration is not enough.

Built by **Jitendra Varma Gadiraju** as a hands-on portfolio project in a Salesforce Developer Edition org.

---

## Business problem

**TechAssist** is a fictional software company. Customers raise support requests by email or through a web form. Before this project:

- cases were not routed, so nobody knew who owned them
- customers got no confirmation that their request was received
- there was no SLA tracking, so overdue cases went unnoticed
- cases could be closed without recording how they were solved
- account managers could not see how many open cases each customer had
- managers had no reporting on workload or performance

## User stories

| # | As a… | I want… | So that… | Built with |
|---|---|---|---|---|
| 1 | Support agent | new cases routed automatically to the right queue | I don't have to sort them by hand | Queues + Case Assignment Rule |
| 2 | Customer | an automatic email when I log a case | I know it was received and have my case number | Web-to-Case + Auto-Response Rule + Email Template |
| 3 | Support manager | every case to get an SLA deadline from its priority | the team knows how fast to respond | Before-save record-triggered Flow |
| 4 | Support manager | overdue open cases flagged, escalated and emailed to me | nothing slips past its SLA | After-save Flow with a Scheduled Path |
| 5 | Support manager | agents unable to close a case without resolution notes | we keep a record of every fix | Validation Rule |
| 6 | Account manager | to see how many open cases each customer Account has | I can spot unhappy customers | Apex trigger + handler class |
| 7 | Support manager | a dashboard of workload, overdue cases and resolution time | I can manage the team | Reports + Dashboard |

---

## Solution overview

### Data model

| Object | Field (API name) | Type | Purpose |
|---|---|---|---|
| Case | `Category__c` | Picklist | Technical, Billing, Account Access, General |
| Case | `SLA_Due_Date__c` | Date/Time | Set automatically from Priority |
| Case | `SLA_Breached__c` | Checkbox | Set automatically when the SLA passes |
| Case | `Resolution_Notes__c` | Long Text Area | Required to close a case |
| Account | `Open_Cases__c` | Number | Maintained by Apex trigger |

Case Status values: **New → Working → Waiting on Customer → Escalated → Closed**

### Case types

| Record type | Support process | Statuses | Categories | Page layout |
|---|---|---|---|---|
| Technical Support | Technical Support Process | all five | Technical, Account Access, General | Technical Case Layout |
| Billing Support | Billing Support Process | New, Working, Waiting on Customer, Closed (no Escalated) | Billing, General | Billing Case Layout |

### Routing and customer communication

- **Queues:** Technical Support Queue, Billing Support Queue
- **Case Assignment Rule – "TechAssist Case Routing":** Record Type = Billing Support → Billing queue; Record Type = Technical Support → Technical queue
- **Web-to-Case:** a customer-facing HTML form (`web-form/techassist-support-form.html`) creates cases with Origin = Web; the Category list adapts to the chosen case type
- **Auto-Response Rule – "TechAssist Case Acknowledgement":** Origin = Web → sends the *Case Received Acknowledgement* template with the case number

### SLA automation (Flows)

**1. Case – Set SLA Due Date** (record-triggered, **before save / Fast Field Updates**)
- Runs when a case is created or its Priority changes
- High = 4 hours, Medium = 24 hours, Low = 72 hours, blank = 24 hours
- Recalculates from the original created time when Priority changes

**2. Case – SLA Breach Escalation** (record-triggered, **after save**, **scheduled path**)
- Scheduled path runs 1 minute after `SLA_Due_Date__c`
- Re-reads the case (Get Records) so cases closed in the meantime are skipped
- If still open: sets `SLA_Breached__c` and `IsEscalated` to true, then emails the support manager

### SLA breach notifications
When an open case passes its SLA Due Date, the `Case - SLA Breach Escalation` flow marks it **Escalated**, ticks **SLA Breached**, emails the support manager, and sends a **Custom Notification** (`SLA_Breach_Alert`) to the case owner in the Salesforce bell and the mobile app. Clicking the notification opens the case.

![SLA breach notification](screenshots/sla-notification.jpg)

### Troubleshooting: email deliverability (DKIM)
During testing, Gmail rejected the SLA alert email with `550 5.7.30 DKIM authentication didn't pass`. The org sends email "from" a gmail.com address, which Salesforce cannot sign with DKIM. I confirmed this with **Setup → Test Deliverability**: Salesforce's own system email arrived, but the user email did not. Because a Developer org cannot verify a domain it doesn't own, I added the Custom Notification as a reliable in-app alert. In production, the fix is to verify the company's sending domain with DKIM keys and send from an Organization-Wide Email Address.

### Data quality

- **Validation rule `Resolution_Notes_Required_To_Close`:**
  `AND(ISPICKVAL(Status, "Closed"), ISBLANK(Resolution_Notes__c))`

### Apex: open cases per Account

Case → Account is a **lookup** relationship, and roll-up summary fields only work on master-detail, so the count is kept by Apex.

- `CaseTrigger` – thin trigger on after insert / update / delete / undelete
- `CaseTriggerHandler` – collects affected Account Ids (old and new), recounts open cases with **one aggregate SOQL query**, and updates the Accounts in one DML statement. It is bulk-safe and skips updates where neither the Account nor the open/closed state changed.
- `CaseTriggerHandlerTest` – 4 test methods (insert, close, delete, move between accounts), **100% pass rate**

### Reports and dashboard

Folder **TechAssist Support Reports**:
1. Open Cases by Queue and Priority (matrix, stacked bar)
2. SLA Breached Open Cases (list)
3. Cases by Category (by record type)
4. Average Resolution Time by Priority

Dashboard **TechAssist Support Overview** shows all four.

---

## Screenshots

<!-- Add your screenshots to a /screenshots folder and update the file names below -->

| Dashboard | Case record |
|---|---|
| ![Dashboard](screenshots/dashboard.png) | ![Case record](screenshots/case-record.png) |

| Web-to-Case form | SLA Breach Flow |
|---|---|
| ![Web form](screenshots/web-form.png) | ![Flow](screenshots/sla-breach-flow.png) |

![Apex test results](screenshots/apex-tests.png)

---

## Project structure

```
force-app/main/default/
├── classes/            CaseTriggerHandler, CaseTriggerHandlerTest
├── triggers/           CaseTrigger
├── objects/Case/       custom fields, record types, support processes, validation rule
├── objects/Account/    Open_Cases__c
├── layouts/            Technical / Billing Case layouts, Account layout
├── flows/              Case_Set_SLA_Due_Date, Case_SLA_Breach_Escalation
├── queues/             Technical / Billing Support queues
├── assignmentRules/    Case routing rule
├── autoResponseRules/  Case acknowledgement rule
├── email/              Case Received Acknowledgement template
├── reports/            TechAssist Support Reports
└── dashboards/         TechAssist Support Overview
manifest/package.xml    metadata list used to retrieve/deploy
scripts/apex/           sampleData.apex – loads demo accounts and cases
web-form/               techassist-support-form.html – Web-to-Case form
```

## How to deploy to your own org

1. Install the [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli) and authorise an org:
   `sf org login web --alias myorg`
2. Deploy: `sf project deploy start --manifest manifest/package.xml --target-org myorg`
3. Run tests: `sf apex run test --class-names CaseTriggerHandlerTest --target-org myorg --result-format human`
4. Load demo data: `sf apex run --file scripts/apex/sampleData.apex --target-org myorg`
5. In `web-form/techassist-support-form.html`, replace the `orgid` and record type Ids with your org's values (Setup → Web-to-Case HTML Generator).

## Design decisions

- **Before-save vs after-save Flow:** the SLA date only changes fields on the same record, so a before-save Flow is used (faster, no extra DML). Scheduled paths and emails need an after-save Flow.
- **Re-checking the record in a scheduled path:** the case may be closed between scheduling and execution, so the Flow re-reads it before escalating.
- **Apex instead of a roll-up:** lookup relationship, so no roll-up summary field; the trigger uses one aggregate query to stay within governor limits.
- **Thin trigger + handler class:** keeps logic testable and makes it easy to add more Case logic later.
- **Validation rule logic:** the formula describes the *invalid* state, which is what blocks the save.
- **Read-only on the layout vs field-level security:** layout read-only is UI-only (admins with "Edit Read Only Fields" can still edit); field-level security would be needed to lock it everywhere.

## Possible next steps

- Business-hours-aware SLAs (Entitlements and Milestones)
- SMS notifications via an Apex callout to a messaging API
- Email-to-Case for inbound customer emails
- Customer satisfaction survey on case close
