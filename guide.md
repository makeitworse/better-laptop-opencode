Welcome to your AI-powered dev environment. All tools are installed globally, but you must **prompt the AI** to use them. The AI won't use them automatically unless you tell it to.

---

## 🏗️ 1. SPEC KIT: The Architect
**When to use:** At the very start of a project, or before adding a massive new feature.
**Why:** It forces the AI to think before it types. It creates a `spec.md`, `plan.md`, and `tasks.md` so the AI doesn't get confused later.

**How to prompt the AI (in OpenCode):**
> *"Use **Spec Kit** to plan out this project. First, create a specification for a [YOUR APP IDEA], then generate the technical plan and task list."*

*(Or use the slash commands after running `specify init --here --ai opencode` in your terminal):*
*   `/speckit.specify` (To define requirements)
*   `/speckit.plan` (To define architecture)
*   `/speckit.tasks` (To break it into steps)

---

## 🗺️ 2. GRAPHIFY: The Cartographer
**When to use:** Hour 4. Your codebase is getting big, and you need the AI to understand how files connect.
**Why:** It builds a map of your entire project so the AI doesn't have to read every single file to figure out where a function is.

**How to prompt the AI (in OpenCode):**
> *"Use the **Graphify** skill to map this codebase. Then, look at the graph and tell me where the database connection is initialized."*

*(Note: You must run `graphify install --platform opencode` in your terminal first).*

---

## 🕷️ 3. OBSCURA: The Spider
**When to use:** When you need the AI to read the latest documentation or scrape a website.
**Why:** It lets the AI bypass its knowledge cutoff and read live web pages.

**How to prompt the AI (in OpenCode):**
> *"Use **Obscura** to fetch the documentation from [https://example.com/docs] and write a React component based on their API."*

*(Or use the slash command):*
*   `/obscura-fetch https://example.com`

---

## 🧠 4. ADVISOR: The Second Opinion (Nemotron)
**When to use:** Hour 5. You are stuck on a bug, or your main coder (DeepSeek) keeps writing broken code.
**Why:** It pauses the main coder, asks a smarter reasoning model for advice, and brings the solution back.

**How to prompt the AI (in OpenCode):**
> `/advisor Review this function. Why is it throwing a null pointer exception?`

---

## 🥷 5. PONYTAIL: The Minimalist
**When to use:** When the AI is yapping too much and wasting tokens.
**Why:** It forces the AI to just give you the code without the "Sure, here is how you do that..." fluff.

**How to prompt the AI:**
> *"Explain how to fix this bug, but keep it in **Ponytail** minimal mode. Give me only the diff."*

---

# ⚡ THE GOLDEN WORKFLOW (How to combine them)

Here is exactly how you use them together in one mega-prompt:

> **Step 1:** *"Use **Spec Kit** to generate a plan for building a user login page."*
> 
> *(AI generates a plan)*
> 
> **Step 2:** *"Great. Now implement the code for step 1 in **Ponytail** minimal mode."*
> 
> *(AI writes the code quickly)*
> 
> **Step 3:** *"Use **Graphify** to map the new files and verify they are connected correctly."*
> 
> *(AI checks the map)*
> 
> **Step 4:** *"`/advisor` Check the login logic for security vulnerabilities."*
> 
> *(Nemotron reviews DeepSeek's work)*

---

### 🛑 REMEMBER:
*   **DeepSeek** is your fast coder.
*   **Nemotron** is your smart advisor.
*   **RTK** saves your tokens in the background (Check it with `rtk gain`).
*   **Restart OpenCode** (`/exit` then `opencode`) after making huge config changes.
