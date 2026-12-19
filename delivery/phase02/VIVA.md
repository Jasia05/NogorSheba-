# Phase 02 viva questions

**Why keep a second profile model?** The existing UserProfile is serialized to a restricted Firestore document for language, onboarding and consent. A separate Hive record can hold local contact details without changing that remote contract.

**What establishes identity?** The current app session and Firebase user must have matching UIDs. A local alias, email string or phone number cannot establish a role. The municipal authority comes from the existing authorized session.

**What prevents stale results?** A controller belongs to a specific session object. Auth changes or Firebase UID changes invalidate it permanently. The controller checks activity before operations and after asynchronous results. A new session opens a new route.

**What happens to photos?** The app bakes orientation, resizes and rebuilds pixels without carrying over metadata. It verifies an isolated staged JPEG before changing the Hive reference. A failed replacement preserves the previous image. Managed cleanup cannot target a gallery original.

**How does Android recovery work?** A pending profile marker stores the owner and request time. Recovery uses the picker once, requires a matching authenticated owner and a fresh marker, and never processes a result without a recorded profile request.

**What happens to personal information after logout or deletion?** Logout clears the visible session while keeping local records for the same UID. Successful remote deletion triggers local UID cleanup. Failed remote deletion retains the local profile. Partial cleanup is reported.

**Why reauthenticate?** A password change is sensitive. The app confirms the current credential, checks the same active user again and asks Firebase to update the credential. Firebase decides whether the new password satisfies its policy.

**Why give a generic reset response?** A requester should not learn which emails belong to accounts. A generic response cannot prove receipt. Delivery and the actual hosted reset page need separate acceptance.

**How is email verification optional?** The verification panel observes status and exposes explicit send and refresh actions. It does not participate in role authorization or initial routing.

**Why avoid counting forReporter directly?** It includes other authors’ reports supported by the user. Separate exact ownership, support and witness checks prevent inflated authored totals.

**What is the complexity of activity aggregation?** A single scan over n local reports with a set of unique IDs uses O(n) expected set work and O(n) extra space. Membership checks can additionally scan confirmation and witness lists, so total time includes those list lengths.

**Can this profile be restored on another phone?** No automatic synchronization is implemented. Device transfer and OS backup are separate mechanisms. App-private storage alone gives no application-level encryption guarantee.

**How do we know Phase 01 is preserved?** All 63 GIS tests passed, the complete GIS paths were hash-checked, and the full application runs were compared against a matching baseline. Existing gallery failures still require separate investigation.
