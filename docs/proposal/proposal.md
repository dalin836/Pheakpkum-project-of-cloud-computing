# Proposal and Architecture Design

- **Team:** Team 3
- **App name:** Matching Words
- **Team repository URL:** https://github.com/dalin836/Pheakpkum-project-of-cloud-computing
- **Report written by:** ENG DALIN (team leader)
- **Date:** 23 December 2026

## 1. The problem and the users

Khmer learners need a simple way to practise vocabulary through short, repeatable matching games. Matching Words lets a learner choose a level, match Khmer vocabulary tiles, and see their score and progress. Learners need their accounts and completed-game progress to persist between sessions and devices, while the team needs a reliable API that can serve the mobile app. Cloud hosting provides a reachable API, durable managed data storage, and room to scale as more learners use the app.

## 2. Features

### Minimum features (we commit to these)

| # | User story | How we will show it works in the demo |
|---|---|---|
| 1 | As a learner, I want to register and sign in so that my game progress is associated with my account. | Register, sign out, sign in, and reopen the profile; the API returns the same account. |
| 2 | As a learner, I want to choose a vocabulary level and play a matching board so that I can practise Khmer words. | Load the level list, open a level, and correctly match its word tiles. |
| 3 | As a learner, I want a completed game saved so that I can see my score and progress later. | Finish a level, show the result dialog, then verify the saved score, stars, XP, and unlock state in the profile or progress screen. |
| 4 | As a learner, I want to compare my score with other players so that I can track my performance. | Open the ranking screen and show the leaderboard returned by the API. |

### Stretch goals (only after the minimum works)

- Add asynchronous game-result processing with Amazon EventBridge and AWS Lambda after the synchronous save flow is reliable.
- Add notifications or additional progress insights based on completed levels.

## 3. Architecture

[Explore the architecture in Archboard](https://archboard.rathpisey.site/share/TKVps872eIAtx56AY0frsw)

![Architecture diagram](../architecture/architecture.svg)

### How a request moves through it

**Flow for user story 1 (registration and sign-in):**

1. The learner's Flutter app sends an HTTPS request to `team3-alb`.
2. `team3-alb` routes it to a healthy FastAPI instance, `team3-api-a` or `team3-api-b`, in a private application subnet.
3. For registration and sign-in, the API validates the input, reads or writes the account in `team3-postgres`, and creates access and refresh tokens.
4. The API returns the profile and tokens through `team3-alb`; the Flutter app shows the signed-in home screen.

**Game and progress flow.** The app submits a completed game to `POST /api/v1/game/results`. The authenticated FastAPI route validates the result, calculates progress, saves it synchronously in PostgreSQL, and returns the updated statistics. The leaderboard reads saved results from PostgreSQL. Level metadata and vocabulary are currently served from the backend's configured word pool; `team3-cache` in the proposed diagram is for cacheable reads and is not yet connected to the application.

**Future event flow.** EventBridge and `team3-process-game-completed` are a stretch design, not part of the current request path. The current backend does not publish `GameCompleted` events, and the Lambda is not deployed; game results are saved synchronously by the API.

### Design decisions

| Decision | Why | What we give up |
|---|---|---|
| Place the application in a VPC across two Availability Zones, with public subnets for the load balancer and private subnets for the API and database. | The load balancer can route around an unhealthy zone, while the API and database are not directly reachable from the internet. | More networking setup and cost than a single public instance. A two-zone design does not make every component automatically highly available. |
| Run the FastAPI service on `team3-api-a` and `team3-api-b` EC2 instances behind an Application Load Balancer. | It fits the existing FastAPI backend and places API capacity in both application subnets behind one public entry point. | The team must patch and monitor instances and configure scaling; this costs more operational effort than a fully managed serverless API. |
| Use Amazon RDS for PostgreSQL in private database subnets, with Multi-AZ deployment for the proposed production-style setup. | PostgreSQL suits the account, game-result, and progress data model; RDS handles backups and managed database operations. | Multi-AZ has higher monthly cost than a single database instance. The team must configure schema changes and protect credentials. |
| Add `team3-cache` for cacheable level and leaderboard reads as a proposed optimization. | These reads can be repeated often; caching them can reduce database read load. | The cache is not implemented in the current backend and requires expiry/invalidation rules to avoid stale results. |
| Use EventBridge and Lambda for game-result follow-up work after the API accepts a result. | Background processing can be retried and scaled independently from the interactive API request. | The event publisher, idempotency handling, monitoring, and failure destination add implementation work; the event path is a stretch goal until deployed. |

### If one Availability Zone fails

If the load balancer is enabled in both public subnets, it can route around a failed zone and send requests to the healthy API instance in the other application subnet. The proposed RDS Multi-AZ deployment can fail over to its standby, though a brief interruption is possible. These protections depend on deploying the load balancer and database in the stated multi-AZ configuration; the diagram alone does not provide automatic failover. If all API instances or the database are unavailable, account and game-data requests stop working.

## 4. AWS services

| Service | Block name(s) in the diagram | What it does in our app | Why this service (one line) |
|---|---|---|---|
| Amazon VPC | `team3-vpc`, public, private application, and private database subnets | Isolates the application network and separates public entry from private compute and data. | Provides explicit network boundaries and security-group control. |
| Application Load Balancer | `team3-alb` | Accepts HTTPS API traffic and routes it to healthy FastAPI instances. | Provides a stable entry point and health-based routing across zones. |
| Amazon EC2 | `team3-api-a`, `team3-api-b` | Runs the FastAPI backend and serves account, level, game, and progress requests. | Runs the existing Python service with control over its runtime and scaling. |
| Amazon RDS for PostgreSQL | `team3-postgres` | Stores learner accounts, game results, and progress. | Provides managed PostgreSQL storage for relational application data. |
| Amazon ElastiCache for Valkey | `team3-cache` | Proposed cache for frequently requested level and leaderboard data; not yet connected to the backend. | Can reduce repeated read load on PostgreSQL when cache behavior is implemented. |
| Amazon EventBridge | `team3-events` | Routes proposed `GameCompleted` events to the background processor. | Decouples event production from follow-up processing. |
| AWS Lambda | `team3-process-game-completed` | Validates a game-result event and idempotently stores its result. | Runs short event-driven work without keeping a separate worker server active. |
| Amazon CloudWatch | `team3-api-logs`, `team3-lambda-logs` | Collects API and function logs and supports basic operational monitoring. | Gives the team a central place to inspect errors and execution activity. |
| AWS Secrets Manager | `team3-db-secret` | Holds the database connection credentials used by the API and Lambda. | Keeps credentials out of source code and instance configuration files. |

## 5. Cost estimate

Make the estimate in the AWS Pricing Calculator (Lab 8) for **one month** of the demo setup, in `us-east-1`.

- **Shared link to the estimate:** `https://calculator.aws/#/estimate?id=b284c185539bb990e02962d1d214fd8cfc122e3a`
- **Monthly total (USD):** 118.46
- **The three most expensive items:** Amazon VPC (43.80), Amazon RDS for PostgreSQL (30.88), Elastic Load Balancing (16.49)

![Pricing Calculator estimate summary](images/01-cost-estimate.png)

| Item | Settings | Monthly cost (USD) |
|---|---|---:|
| Amazon VPC | VPC estimate including NAT gateway and public IPv4 address usage, as shown in the shared calculator estimate | 43.80 |
| Amazon RDS for PostgreSQL (`team3-postgres`) | 1 × `db.t3.micro`, Multi-AZ, On-Demand, 730 h, 20 GB gp3 | 30.88 |
| Elastic Load Balancing (`team3-alb`) | 1 Application Load Balancer, 730 h | 16.49 |
| Amazon EC2 (`team3-api-a`, `team3-api-b`) | 2 × `t3.micro`, Linux, On-Demand, 730 h, 8 GB gp3 each | 16.46 |
| Amazon ElastiCache for Valkey (`team3-cache`) | 1 × `cache.t3.micro` node, On-Demand, 730 h | 9.93 |
| Amazon CloudWatch Logs | 1 GB of logs ingested | 0.50 |
| AWS Secrets Manager (`team3-db-secret`) | 1 secret | 0.40 |
| Amazon EventBridge and AWS Lambda | Stretch goal; demo-level event volume | 0.00 |
| **Total** | | **118.46** |


This assumes every resource runs all month (730 hours), which is more than the team's 50 USD credit. At about 3.95 USD per day, the credit would last about 13 days. We will therefore create the billable resources only for build and demo sessions and remove them afterwards. The load balancer, NAT gateway, and cache node must be deleted because they cannot be stopped.

## 6. Team and roles

Roster and role assignments below are copied from the team's existing Lambda plan; confirm that the assignments are still correct. Student IDs were not present in the repository.

| Member | Student ID | Role | Owns in the diagram | Backup for |
|---|---|---|---|---|
| RA SOCHEATEY | `e20221446` | Infrastructure | VPC, subnets, load balancer, instances | ENG DALIN |
| DOUEUNG SREYPY | `e20220337` | Backend | API, database, Lambda function | KAING SOPHEA |
| KAING SOPHEA | `e20220329` | Frontend | Flutter app and how it calls the API | VICHETH SOKHSEDTHA |
| ENG DALIN | `e20220539` | Quality and documents; team leader | Diagram file, README, proposal, integration checks | DOUEUNG SREYPY |
| VICHETH SOKHSEDTHA | `e20221548` | Frontend | Flutter screens and API integration | KAING SOPHEA |

## 7. Risks

| Risk | What we will do if it happens |
|---|---|
| Learner Lab permissions may block one or more proposed AWS services or resource types. | Check permissions early, record the blocked service, and agree on a permitted alternative with the instructor before building dependent components. |
| Multi-AZ RDS, EC2, and load-balancer charges may exceed the team's available 50 USD credit. | Use the calculator before deployment, keep the demo running only when needed, and stop or delete billable resources after each session. |
| The EventBridge/Lambda result flow is not implemented in the current app. | Keep it a stretch goal; first demonstrate account, level, game-result, and progress flows with the API. |
| Only one member may know how to update a key part of the architecture. | Pair on the first deployment and keep the diagram, run steps, and recovery notes in the repository. |

## 8. Plan until the next milestone

| Task | Owner | Done when | Due |
|---|---|---|---|
| Confirm roster, roles, and student IDs | ENG DALIN and all members | Every row in section 6 is confirmed | 28 December 2026 |
| Draw the AWS design in Archboard and export the SVG | RA SOCHEATEY with ENG DALIN reviewing | Read-only link opens and exported SVG matches the editor | 28 December 2026 |
| Complete the one-month AWS Pricing Calculator estimate and screenshot | RA SOCHEATEY | Share link, total, top three costs, and screenshot are in section 5 | 28 December 2026 |
| Review proposal and merge the reviewed pull request into the default branch | All members; ENG DALIN coordinates | Team approves the report and the merged default branch contains both required files | 28 December 2026 |

