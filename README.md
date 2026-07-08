Property Management Platform — Architecture & Data Model

Stack: Rails 7.1 API-only, PostgreSQL 15, Sidekiq + Redis, ActionCable, ActiveStorage (S3), Pundit, JWT auth (Devise + devise-jwt or doorkeeper), jsonapi-serializer for responses, Stripe (or Plaid + Dwolla) for ACH/card rent collection, prawn or a headless-Chrome PDF service for report exports. Frontend is a separate React app consuming the JSON API — not covered here.


1. Core domain models

Identity & access


Organization — the property management company (tenant root, even in a single-org deployment this is worth having from day one so you never have to retrofit multi-tenancy)

name, subdomain, plan, settings (jsonb)



User — polymorphic identity for every human in the system

email, password_digest, first_name, last_name, phone, role (enum: admin, manager, owner, tenant, vendor), organization_id, confirmed_at



Membership (join model, if a user can have different roles across properties) — user_id, property_id, role


Property structure


Property — organization_id, name, address, city, state, zip, property_type (enum: residential, commercial, mixed), owner_id
Unit — property_id, unit_number, bedrooms, bathrooms, sqft, market_rent_cents, status (enum: vacant, occupied, unavailable)
Owner — organization_id, user_id (nullable if owner has no login), name, payout_method
Vendor — organization_id, name, trade (e.g. plumbing, electrical), contact_info, insurance_expires_on


Leasing (Rent Roll)


Lease — unit_id, tenant_id (User), start_date, end_date, rent_cents, deposit_cents, status (enum: draft, active, ended, evicted), billing_day
LeaseTenant (join, supports co-tenants) — lease_id, user_id, is_primary
Rent Roll itself is a read model / report, not a table — it's a query joining Unit + Lease + latest RentCharge/Payment status, exposed via Reports::RentRollService.


Income / Expense + Ledger


Account (chart of accounts, keeps books proper double-entry-ish) — organization_id, name, category (enum: income, expense, asset, liability), code
Transaction — the actual income/expense entry

organization_id, property_id, unit_id (nullable), lease_id (nullable), account_id, vendor_id (nullable), amount_cents, transaction_type (enum: charge, payment, expense, adjustment, refund), memo, occurred_on, created_by_id



LedgerEntry — derived/materialized running balance per lease or per property, rebuilt from Transaction rows (debit_cents, credit_cents, balance_cents, entry_date). Keeping this as its own table (rather than computing on the fly every request) makes the Ledger and Cash Flow modules fast to query.
RentCharge — the specific "rent is due" record that Collect Rent and Rent Roll both read

lease_id, amount_cents, due_on, status (enum: pending, paid, partial, late, waived), late_fee_cents





Collect Rent (payments)


PaymentMethod — user_id, provider (stripe/plaid), external_id, type (enum: bank_account, card), is_default
Payment — rent_charge_id (nullable, could also cover deposits/fees), lease_id, payment_method_id, amount_cents, status (enum: pending, processing, succeeded, failed, refunded), provider_reference, processed_at

A successful Payment creates a corresponding Transaction (payment type) via a service object — this is the seam between the payment rail and the ledger.





Work Orders & Requests


MaintenanceRequest — tenant-facing intake (Requests module)

unit_id, submitted_by_id, category, description, priority (enum: low, medium, high, emergency), status (enum: submitted, triaged, converted, closed)



WorkOrder — internal execution record (Work Orders module); can originate from a MaintenanceRequest or be created directly by a manager

property_id, unit_id (nullable), maintenance_request_id (nullable), vendor_id (nullable), assigned_to_id, title, description, status (enum: open, scheduled, in_progress, on_hold, completed, cancelled), priority, scheduled_at, completed_at, cost_cents



WorkOrderUpdate — timestamped activity log / comments on a work order — work_order_id, user_id, note, status_change (nullable)


Photos


Use ActiveStorage attachments directly on Property, Unit, WorkOrder, MaintenanceRequest rather than a bespoke Photo model — has_many_attached :photos. If you need captions/ordering/albums, add a thin PhotoAttachment join model wrapping the blob with caption, position, attachable_type/id.


Chat


Conversation — organization_id, subject (nullable), conversationable_type/id (nullable, e.g. tied to a WorkOrder or Lease)
ConversationParticipant — conversation_id, user_id, last_read_at
Message — conversation_id, sender_id, body, created_at

Delivered in real time over ActionCable; last_read_at drives unread badges.





Reports & Cash Flow

No new persisted tables beyond what's above — both are read-side concerns:


Reports — service objects (Reports::IncomeStatementService, Reports::RentRollService, Reports::DelinquencyService, Reports::OwnerStatementService) that query Transaction/LedgerEntry/Lease and render JSON, CSV, or PDF.
Cash Flow — Reports::CashFlowService buckets Transaction rows by month/property and nets income against expenses; optionally cached in a CashFlowSnapshot table (organization_id, property_id, period, income_cents, expense_cents, net_cents) refreshed nightly by a Sidekiq job if live aggregation gets slow at scale.


Cross-cutting


Notification — user_id, notifiable_type/id, kind, read_at (rent due, work order update, new message, etc.)
AuditLog — organization_id, user_id, action, auditable_type/id, changes (jsonb) — worth having in a finance-adjacent app from day one.



2. Entity relationship overview

#mermaid-rm5-r1 { font-family: "Anthropic Sans", system-ui, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; font-size: 16px; fill: rgb(229, 229, 229); }
#mermaid-rm5-r1 .edge-animation-slow { stroke-dashoffset: 900; animation: 50s linear 0s infinite normal none running dash; stroke-linecap: round; stroke-dasharray: 9, 5 !important; }
#mermaid-rm5-r1 .edge-animation-fast { stroke-dashoffset: 900; animation: 20s linear 0s infinite normal none running dash; stroke-linecap: round; stroke-dasharray: 9, 5 !important; }
#mermaid-rm5-r1 .error-icon { fill: rgb(204, 120, 92); }
#mermaid-rm5-r1 .error-text { fill: rgb(51, 135, 163); stroke: rgb(51, 135, 163); }
#mermaid-rm5-r1 .edge-thickness-normal { stroke-width: 1px; }
#mermaid-rm5-r1 .edge-thickness-thick { stroke-width: 3.5px; }
#mermaid-rm5-r1 .edge-pattern-solid { stroke-dasharray: 0; }
#mermaid-rm5-r1 .edge-thickness-invisible { stroke-width: 0; fill: none; }
#mermaid-rm5-r1 .edge-pattern-dashed { stroke-dasharray: 3; }
#mermaid-rm5-r1 .edge-pattern-dotted { stroke-dasharray: 2; }
#mermaid-rm5-r1 .marker { fill: rgb(161, 161, 161); stroke: rgb(161, 161, 161); }
#mermaid-rm5-r1 .marker.cross { stroke: rgb(161, 161, 161); }
#mermaid-rm5-r1 svg { font-family: "Anthropic Sans", system-ui, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; font-size: 16px; }
#mermaid-rm5-r1 p { margin: 0px; }
#mermaid-rm5-r1 .entityBox { fill: transparent; stroke: rgb(161, 161, 161); }
#mermaid-rm5-r1 .relationshipLabelBox { fill: rgb(204, 120, 92); opacity: 0.7; background-color: rgb(204, 120, 92); }
#mermaid-rm5-r1 .relationshipLabelBox rect { opacity: 0.5; }
#mermaid-rm5-r1 .labelBkg { background-color: rgba(204, 120, 92, 0.5); }
#mermaid-rm5-r1 .edgeLabel { background-color: transparent; }
#mermaid-rm5-r1 .edgeLabel .label rect { fill: transparent; }
#mermaid-rm5-r1 .edgeLabel .label text { fill: rgb(229, 229, 229); }
#mermaid-rm5-r1 .edgeLabel .label { fill: rgb(161, 161, 161); font-size: 14px; }
#mermaid-rm5-r1 .label { font-family: "Anthropic Sans", system-ui, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; color: rgb(229, 229, 229); }
#mermaid-rm5-r1 .edge-pattern-dashed { stroke-dasharray: 8, 8; }
#mermaid-rm5-r1 .node rect, #mermaid-rm5-r1 .node circle, #mermaid-rm5-r1 .node ellipse, #mermaid-rm5-r1 .node polygon { fill: transparent; stroke: rgb(161, 161, 161); stroke-width: 1px; }
#mermaid-rm5-r1 .relationshipLine { stroke: rgb(161, 161, 161); stroke-width: 1px; fill: none; }
#mermaid-rm5-r1 .marker { stroke-width: 1; fill: none !important; stroke: rgb(161, 161, 161) !important; }
#mermaid-rm5-r1 [data-look="neo"].labelBkg { background-color: rgba(204, 120, 92, 0.5); }
#mermaid-rm5-r1 .node .neo-node { stroke: rgb(161, 161, 161); }
#mermaid-rm5-r1 [data-look="neo"].node rect, #mermaid-rm5-r1 [data-look="neo"].cluster rect, #mermaid-rm5-r1 [data-look="neo"].node polygon { stroke: url("#mermaid-rm5-r1-gradient"); filter: drop-shadow(rgb(185, 185, 185) 1px 2px 2px); }
#mermaid-rm5-r1 [data-look="neo"].node path { stroke: url("#mermaid-rm5-r1-gradient"); stroke-width: 1px; }
#mermaid-rm5-r1 [data-look="neo"].node .outer-path { filter: drop-shadow(rgb(185, 185, 185) 1px 2px 2px); }
#mermaid-rm5-r1 [data-look="neo"].node .neo-line path { stroke: rgb(161, 161, 161); filter: none; }
#mermaid-rm5-r1 [data-look="neo"].node circle { stroke: url("#mermaid-rm5-r1-gradient"); filter: drop-shadow(rgb(185, 185, 185) 1px 2px 2px); }
#mermaid-rm5-r1 [data-look="neo"].node circle .state-start { fill: rgb(0, 0, 0); }
#mermaid-rm5-r1 [data-look="neo"].icon-shape .icon { fill: url("#mermaid-rm5-r1-gradient"); filter: drop-shadow(rgb(185, 185, 185) 1px 2px 2px); }
#mermaid-rm5-r1 [data-look="neo"].icon-shape .icon-neo path { stroke: url("#mermaid-rm5-r1-gradient"); filter: drop-shadow(rgb(185, 185, 185) 1px 2px 2px); }
#mermaid-rm5-r1 :root { --mermaid-font-family: "Anthropic Sans",system-ui,"Segoe UI",Roboto,Helvetica,Arial,sans-serif; }ownscontainshasgeneratespaid byrecordshashasconverts_toassigned_tois tenant onsendsORGANIZATIONPROPERTYUNITLEASERENT_CHARGEPAYMENTTRANSACTIONWORK_ORDERMAINTENANCE_REQUESTVENDORUSERMESSAGE

(Full field-level schema is in section 1 above — this diagram shows relationships only.)


3. Module → API surface

ModuleKey endpointsBacking modelsIncome/ExpenseGET/POST /transactions, GET /accountsTransaction, AccountRent RollGET /properties/:id/rent_rollUnit, Lease, RentChargeLedgerGET /leases/:id/ledger, GET /properties/:id/ledgerLedgerEntry, TransactionWork OrdersGET/POST/PATCH /work_orders, POST /work_orders/:id/updatesWorkOrder, WorkOrderUpdate, VendorPhotosPOST /photos (polymorphic upload), DELETE /photos/:idActiveStorage attachmentsReportsGET /reports/income_statement, /rent_roll, /delinquency, /owner_statementReport services (read-only)Cash FlowGET /properties/:id/cash_flow?period=Transaction, CashFlowSnapshotCollect RentPOST /payment_methods, POST /rent_charges/:id/payPaymentMethod, Payment, RentChargeRequestsGET/POST /maintenance_requests, POST /maintenance_requests/:id/convertMaintenanceRequestChatGET/POST /conversations, POST /conversations/:id/messages, ActionCable MessagesChannelConversation, Message

Standard cross-module endpoints: POST /auth/login, POST /auth/refresh, GET /notifications.


4. Roles & authorization (Pundit)

RoleCan seeCan't doAdminEverything in their organization—ManagerAssigned properties, all modules for those propertiesOrg-level billing/settingsOwnerRead-only Reports, Cash Flow, Ledger for properties they ownCreate work orders, access other owners' dataTenantTheir own lease, ledger, requests, chat, rent paymentAny other tenant's data, financial reportsVendorWork orders assigned to them, chat tied to those work ordersEverything else

Scope every Pundit policy off Organization first, then role, then object ownership (lease.tenant_id == current_user.id, etc.) — this is the pattern that prevents cross-tenant data leaks.


5. Background jobs (Sidekiq)


RentChargeGeneratorJob — nightly, creates the next period's RentCharge per active lease based on billing_day
LateFeeAssessorJob — nightly, flags overdue RentCharge rows and applies late fees
PaymentProcessorJob — async call to Stripe/Plaid, updates Payment status, writes the resulting Transaction
RentReminderJob — sends notification/email N days before due_on
CashFlowSnapshotJob — nightly rollup if you choose to materialize Cash Flow
WorkOrderSlaJob — flags work orders open past an SLA threshold
ReportExportJob — generates PDF/CSV reports async, notifies user when ready (for anything non-trivial in size)



6. Third-party integrations


Payments: Stripe Connect (card + ACH, handles owner payouts via Connect accounts) or Plaid (bank verification) + Dwolla (ACH transfer) — Stripe Connect is simpler to start with since it also handles payouts to owners.
Storage: S3 via ActiveStorage for photos, documents, report exports.
Real-time: ActionCable (Redis adapter) for Chat and live work order/payment status updates.
Email/SMS: SendGrid/Postmark + Twilio for notifications.
PDF generation: Prawn (in-process) is fine for statements/rent rolls; for pixel-perfect reports, a Grover/Puppeteer-based HTML-to-PDF service scales better.



7. Suggested build order (phased)


Foundation — Organization, User, auth (JWT), Property, Unit, Owner, Pundit skeleton
Leasing core — Lease, LeaseTenant, Rent Roll read endpoint
Money core — Account, Transaction, LedgerEntry, Ledger endpoints, Income/Expense CRUD
Collect Rent — RentCharge generation job, PaymentMethod, Payment, Stripe integration, webhook handling
Maintenance — MaintenanceRequest, WorkOrder, WorkOrderUpdate, Vendor, Photos (ActiveStorage) on both
Reports & Cash Flow — service objects layered on top of steps 2-5 (this module has almost no new schema, so it's cheap once the money/lease data exists)
Chat & Notifications — Conversation/Message/ActionCable, Notification model wired into jobs from steps 4-5
Hardening — AuditLog, background job monitoring, report export queue, owner-facing read-only scoping


This order front-loads the modules everything else depends on (leasing + money) and pushes the two purely-derived modules (Reports, Cash Flow) to the point where they're nearly free.


8. Notes on scaling decisions made here


Money stored as integer cents (*_cents columns), never floats — standard Rails/finance practice, avoids rounding bugs.
LedgerEntry and CashFlowSnapshot are optional materializations. Start by computing Ledger and Cash Flow live from Transaction; only add the materialized tables if query performance becomes a problem at scale. Don't build both from day one.
Organization on every table (directly or via association) even though you're not launching multi-tenant — retrofitting tenant isolation into a live finance app is far more painful than carrying an extra foreign key from the start.
MaintenanceRequest and WorkOrder are separate models rather than one — tenants shouldn't see internal fields (vendor cost, scheduling notes) that live on the WorkOrder, and not every request becomes a work order (some get closed as duplicates/not-actionable).