# Self Evaluator — Three Engines: R&D, Competition, and Alignment

You've actually designed three distinct products that work as one. Let's R&D each separately — what exists, what beats it, how to compete — then align them into a single build plan.

---

## Engine 1: Daily Situational Check-in (the faith-guidance chatbot)

*(Covered in depth already — recap for context, since it anchors the other two.)*

**What it is:** a quick daily mood/situation check-in, matched to curated Quran/Hadith/dua content, reframed as gentle reflection rather than a lecture.

**Competitive landscape:** crowded on "Islamic Q&A chatbot" (Hafiz AI, Ask AiDeen, Maarifa, Aalim, a dozen others), empty on "situational, mood-matched, relationship-building daily guidance."

**How to win:** don't compete as a reference tool. Win on the follow-up loop — the app remembering yesterday's state and checking in today — which none of the Q&A-style competitors do, because they're built for one-off lookups, not an ongoing relationship.

**Status:** this is still your first ship. Everything below assumes Engine 1 exists and is generating usage data before Engines 2 and 3 get built.

---

## Engine 2: Life Category Deep-Dive (the MCQ sessions)

**What this actually is, in market terms:** you've independently reinvented the **Wheel of Life** — a 60-year-old coaching tool (Paul J. Meyer, 1960s) that rates satisfaction across life categories (career, health, relationships, family, etc.) to reveal imbalance. It's extremely well established: dozens of apps already do this (LifeWheel, Wheel of Life: Self-Knowledge, upcoach, Life Note), coaches use it as a standard first-session tool, and <cite index="146-1">niche-specific versions already exist for parents, entrepreneurs, and other specific audiences.</cite>

**The honest read:** the *category-scoring* idea itself is not new or defensible — you will not win by "inventing" a life-balance wheel. But almost everything on the market has the same weakness, and it's exactly the one you're already describing:

**What every competitor gets wrong:** <cite index="145-1">most Wheel of Life tools are a one-time, single-session rating exercise</cite> — rate 8-10 categories from 1-10, see a wheel shape, get a generic canned tip per category, done. <cite index="150-1">The most common mistake people make with these tools is treating it as a one-time event instead of a repeated check-in.</cite> None of them dig deeper. None of them ask a smart follow-up question when a category scores low. That's your entire opening.

**How to actually win this engine:**
1. **Session-based, not one-form.** You're already thinking about this correctly — a couple of MCQs per sitting, not a 40-question wall at once. This mirrors how a real intake conversation works and dramatically reduces the abandonment that kills long survey-style tools.
2. **AI that digs deeper, adaptively.** This is the real differentiator. Static wheels stop at "you rated Family Life a 3." Your version should follow a low score with a smart, specific next question — "what's the biggest source of tension in family life right now?" — the same way a good coach or therapist actually works, not a fixed questionnaire. This alone puts you ahead of essentially every app in this search.
3. **Conditional branching** (parenting category only if married, sibling-focused questions adjusted if the person is an only child, etc.) — obvious, but almost none of the competing apps personalize this way. Most just let you manually delete a category.
4. **The Islamic layer is your actual moat here**, same as Engine 1: a low score in a category doesn't just get a generic tip, it gets tied to relevant guidance — low "family life" pulls in guidance on ties of kinship (silat-ur-rahim), low "health" ties to guidance on the body as an amanah (trust), etc. No wheel-of-life competitor has this, and it's the same content bank you're already building for Engine 1 — genuinely reusable infrastructure, not extra work.
5. **Track it over time, don't just snapshot it.** Most competitors do occasional retakes at best. A running trend line per category, tied to the same person's daily Engine 1 check-ins, is a much richer picture than any static wheel app offers.

**Output format:** you already described this well — a markup/printable summary after each session. Keep that; it matches what users of these tools already expect (most competing apps explicitly offer a downloadable/printable report as a core feature), but yours should read like a reflective note from a mentor, not a chart with generic tips.

---

## Engine 3: Muhasabah Pool (anonymous aggregate peer feedback)

*(Covered in depth already — recap for context.)*

**What it is:** people who know you contribute structured, anonymous input about specific traits/categories; nothing is shown until enough responses accumulate, and it's delivered as a synthesized reflective pattern, never a raw message.

**Competitive landscape:** the direct ancestors of this idea (Sarahah, NGL) were both shut down / regulatorily banned after becoming bullying vectors, despite promising AI moderation. The safer cousins (Culture Amp, Lattice, 360-review tools) exist but are corporate-HR-flavored and have zero faith/self-growth framing.

**How to win without repeating their failure:** the aggregate-only, minimum-threshold, structured-rating design (already detailed) is what makes this different in kind, not just in branding, from the apps that got banned. This is also your biggest legal/trust liability if built carelessly — treat the safety architecture as core product, not a compliance checkbox.

**Status:** build this last. Not just because it's highest-risk — it's structurally impossible to launch well until you have real users, because the whole safety model depends on a minimum number of respondents before anything unlocks. A pool of 3 friends can't hit a 5-response threshold. This engine needs Engine 1 and 2 to have already built a user base.

---

## How the Three Align Into One Product

Here's the part that makes this a system instead of three separate apps bolted together:

```
 Engine 1 (Daily)          Engine 2 (Periodic)         Engine 3 (Ongoing)
 Situational check-in  →   Life-category deep-dive →   Anonymous peer pattern
 "How are you today?"      "Let's dig into Family"     "How others perceive you"
        │                          │                            │
        └──────────────┬───────────┴─────────────┬──────────────┘
                        ▼                         ▼
              Shared guidance content bank   Unified growth profile
              (Quran/Hadith/dua, tagged      (self-reported + peer-
               by situation & category)       perceived, over time)
```

- **Engine 1 feeds Engine 2**: patterns in daily check-ins (e.g., recurring stress tagged "family") can *prompt* someone toward a relevant Engine 2 deep-dive session — "you've mentioned family tension a few times this week, want to do a deeper reflection on this?" That's a natural, non-pushy trigger for engagement between the two.
- **Engine 2 feeds Engine 1**: once you know someone's weak categories, the daily check-in's guidance can be gently weighted toward those areas instead of being generic.
- **Engine 3 feeds Engine 2**: anonymous peer patterns become another data point *inside* the same category structure — "you rated your own patience an 8, but the pattern from people around you suggests otherwise" is a genuinely powerful moment of self-awareness, and it's only possible because both engines share the same category taxonomy.
- **One content bank powers all three** — the curated, vetted guidance content (verses, hadith, duas, tagged by situation and by life category) is built once and reused everywhere. This is the actual technical leverage point: build that content bank well from day one, because Engines 1, 2, and 3 all draw from it.

---

## Build Order (given you're one person)

1. **Engine 1** — ship first, as already planned. Also do double duty: every situation/category tag you build here becomes the taxonomy backbone for Engine 2.
2. **Engine 2** — build once Engine 1's content bank exists and you've seen which categories/situations actually come up for real users. Start with 4–5 categories (not "and many more" — pick the highest-signal ones from real Engine 1 usage data), add conditional branching (marital status → parenting) early since it's cheap to build and meaningfully improves relevance.
3. **Engine 3** — only once you have enough real users that the minimum-threshold aggregation is actually achievable. Treat this as a v2/v3 feature, not part of the MVP conversation at all right now.

---

## Shipping Plan: Privacy, Legal & Market-Safety Layer

Everything above is product design. This section is what actually keeps the app on the store shelves and out of legal trouble — treat it as a real part of the build, not paperwork you do at the end.

### 1. Privacy Policy — what it must actually cover for this app

Generic privacy policy templates won't cut it here because you're collecting genuinely sensitive categories of data: mood/emotional state (Engine 1), detailed life-category responses including marital/family/health information (Engine 2), and interpersonal feedback about named individuals (Engine 3). Your policy needs to explicitly state:
- **What's collected**: check-in responses, MCQ answers, any free-text input, peer feedback ratings, account/profile info.
- **Why**: personalization of guidance, aggregate reporting — be specific, not vague ("to improve your experience" isn't enough for app store review anymore).
- **Retention**: how long you keep raw responses vs. aggregated data. Recommend: raw individual peer-feedback submissions are deleted immediately after being folded into an aggregate (you don't need to keep them — this also removes a whole category of data-breach risk).
- **Third parties**: name every service that touches user data (Firebase, any AI/LLM API you call, analytics tools) — app stores now require this to be itemized, not bundled as "our partners."
- **User rights**: account deletion, data export, and a real (not decorative) way to exercise both from inside the app.
- **Age**: an explicit minimum age statement (recommend 17+ given Engine 3's history in this category), and language stating the app is not directed at children — this specific phrase matters for both Apple/Google policy and regulatory exposure.

### 2. Terms of Service — the clauses that actually protect you

- **Religious guidance disclaimer**, front and center, not buried: content is for reflection and general knowledge, sourced from established texts, and is explicitly *not* a fatwa or substitute for a qualified scholar — repeat this at the point of first chatbot use, not just in the ToS text.
- **Not medical/mental health advice** disclaimer, especially given Engine 1 touches emotional state — same pattern as above, state it, don't just legally document it.
- **User-generated content clause** for Engine 3: users are responsible for what they submit, you reserve the right to remove content and suspend accounts, and you're not liable for the accuracy of peer-submitted ratings.
- **Limitation of liability**: standard "app provided as-is" language, capped liability, no guarantee of outcomes from using the app.
- **Account termination rights**: explicit right to suspend/ban for abuse — this is what actually lets you enforce the Engine 3 safety rules from earlier, not just a design intention.

### 3. Engine-3-specific requirements (this is the part app stores actually check)

Both Apple and Google have explicit review requirements for apps with user-generated content and anonymous interactions — this isn't optional polish, apps get rejected or pulled without it:
- A working **report/flag mechanism** on any peer-submitted content path.
- A working **block** function.
- Published **contact information** for abuse reports, monitored and actually responded to.
- A documented **content moderation process** you can describe if asked during app review (this is precisely where NGL's claims fell apart under FTC scrutiny — don't claim moderation you haven't actually built and tested).
- Given Sarahah/NGL's history, expect extra review scrutiny on anything resembling "anonymous messaging" — the aggregate-only, threshold-gated design from earlier isn't just good product design, it's your actual argument to reviewers that this isn't the same category of app that got banned.

### 4. Local + regional law (relevant given your context)

- Pakistan's Prevention of Electronic Crimes Act (PECA) has provisions covering harassment and defamation via electronic communication — directly relevant to Engine 3's peer-feedback content, another reason the aggregate/no-raw-message design matters legally, not just ethically.
- If you take any international users (likely, given app stores are global), general data-protection hygiene (clear consent, deletion rights, data minimization) covers most of GDPR/CCPA-style expectations even if you're not formally targeting the EU/US.

### 5. Pre-launch legal checklist (tie this to the earlier launch roadmap)

- [ ] Privacy Policy live at a real URL, linked in-app and in store listings
- [ ] Terms of Service live, with the disclaimers above front-loaded, not buried on page 4
- [ ] Age-gate at signup (17+) with real enforcement, not just a checkbox claim
- [ ] Report + block functionality built and tested before Engine 3 ever ships
- [ ] Data deletion request flow built and tested
- [ ] Store listing data-safety forms (Apple's privacy "nutrition label," Google's Data Safety section) filled out accurately — mismatches between what you declare and what the app actually does is a common rejection/removal trigger
- [ ] A support contact channel that's actually monitored before you start advertising

---

## Two Prompts for Your AI Coding Agent

Use these with whatever agent you're running against your actual Flutter codebase (Claude Code, Cursor, etc.). Run Prompt 1 first to generate the guide; feed that guide into Prompt 2 whenever you ask the agent to build a feature.

### Prompt 1 — Generate the codebase guide

```
You are auditing a Flutter project. Go through the entire `lib/` folder,
recursively, file by file. Do not skip any file, including small utility
or model files.

For every .dart file, produce an entry containing:
- File path
- One-line purpose (what this file is responsible for)
- Every class/widget defined, with a one-line description of each
- Every public function/method: name, parameters (with types), return
  type, and a one-line description of what it does
- State management used in this file (Provider/Riverpod/Bloc/GetX/
  setState/other) if applicable
- Any external API calls or endpoints referenced (include the URL or
  service name)
- Any Firebase collections/paths, database tables, or storage buckets
  referenced
- Internal imports (which other project files this file depends on)
- External package imports used

After documenting every file, produce a MASTER INDEX section at the top
of the output with:
1. A feature-to-file map: for each major feature/screen in the app,
   list which files are involved (e.g., "Login flow -> auth_service.dart,
   login_screen.dart, user_model.dart")
2. A list of any files whose purpose is unclear, that appear unused,
   or that look like dead code — flag these for human review, do not
   delete anything
3. A short summary of the overall architecture pattern used in this
   project (folder structure convention, state management approach,
   navigation approach)

Output everything as a single well-structured Markdown file at
docs/CODEBASE_GUIDE.md. Use consistent headers per file so it's easy
to search. Do not modify any existing code — this is a read-only
documentation pass.
```

### Prompt 2 — Feature build prompt (reusable template)

```
Before making any changes, read docs/CODEBASE_GUIDE.md in full. This
is the authoritative map of the codebase — use it to identify which
existing files are relevant to this task before writing any new code.

Task: {DESCRIBE THE FEATURE — e.g., "Build Engine 2: a session-based
life-category MCQ assessment with conditional branching (e.g., only
show parenting questions if marital status == married), and an AI
follow-up question generator that digs deeper on low-scoring
categories."}

Requirements:
- Follow the existing architecture, naming conventions, and state
  management pattern documented in CODEBASE_GUIDE.md — do not
  introduce a new pattern unless the existing one genuinely cannot
  support this feature (explain why if so).
- Reuse existing shared infrastructure (e.g., the guidance content
  bank, auth, navigation) instead of duplicating it — check the
  feature-to-file map first.
- After implementation, update docs/CODEBASE_GUIDE.md: add entries
  for any new files, and update entries for any modified files, so
  the guide stays accurate.
- Flag anywhere this feature touches user data collection, so it can
  be checked against the app's privacy policy scope.

Do not proceed with implementation until you've confirmed which
existing files this touches, based on the guide.
```

Run Prompt 1 once now, and re-run it periodically (or just ask the agent to update the guide, per Prompt 2's built-in instruction) as the codebase grows — a stale guide is worse than no guide, since it'll confidently point to files that no longer work the way it says.

