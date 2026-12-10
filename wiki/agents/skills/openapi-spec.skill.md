# OpenAPI Specification Skill

This skill provides a deterministic, repeatable algorithm for creating, validating, maintaining, and documenting API specifications using **OpenAPI 3.0/3.1** format. All ArchRef 2.0 projects must follow this standard.

---

## 1. When to Create OpenAPI Specs

Create an OpenAPI specification whenever:
- A new ArchRef 2.0 project is initialized
- New API endpoints are added to the Lambda functions
- Authentication schemes change
- Request/response schemas are updated
- API Gateway routes are modified
- Documentation needs to reflect API behavior

---

## 2. Directory Structure

All OpenAPI specifications belong in the `src/<project>/specs/` directory.

```
src/<project>/specs/
├── README.md                       # API overview, authentication, endpoint reference
├── openapi.yaml                    # Main OpenAPI 3.0+ definition (primary file)
└── components/                     # (Optional) Reusable schemas for multi-file specs
    ├── schemas/
    │   ├── User.yaml
    │   ├── Error.yaml
    │   ├── LoginRequest.yaml
    │   ├── LoginResponse.yaml
    │   └── ...
    ├── responses/
    │   ├── UserResponse.yaml
    │   ├── ErrorResponse.yaml
    │   ├── UnauthorizedResponse.yaml
    │   └── ...
    └── parameters/
        ├── UserIdParam.yaml
        ├── StageParam.yaml
        └── ...
```

**Storage rule**: Specifications are **NOT** versioned in subdirectories (e.g., `v1/`, `v2/`). Use OpenAPI's built-in `info.version` field instead.

---

## 3. OpenAPI File Structure

### 3.1 Minimum Viable OpenAPI (single-file spec)

Every `openapi.yaml` must include:

```yaml
openapi: 3.0.3  # Or 3.1.0 for newer projects
info:
  title: <Project> API
  version: 1.0.0
  description: >
    Description of the API and its purpose.
    Can span multiple lines.
  contact:
    name: API Support
    email: support@example.com
  license:
    name: ISC
    url: https://opensource.org/licenses/ISC

servers:
  - url: https://<domain>/api
    description: Production environment
    variables:
      stage:
        default: prod
  - url: http://localhost.ministack.cloud:4566/restapis/{apiId}/prod/_user_request_
    description: Local MiniStack development
    variables:
      apiId:
        default: (insert-ministack-api-id)

# Security schemes define auth methods (Cognito, API keys, etc.)
components:
  securitySchemes:
    CognitoAuth:
      type: http
      scheme: bearer
      bearerFormat: JWT
      description: >
        Cognito User Pool JWT token (id_token from /login endpoint).
        Include in Authorization header: Authorization: Bearer <id_token>

  schemas:
    # Define all reusable request/response objects here
    User:
      type: object
      properties:
        userId:
          type: string
          format: uuid
          description: Unique user identifier
        email:
          type: string
          format: email
          description: User email address
        firstName:
          type: string
          description: User first name
        lastName:
          type: string
          description: User last name
        createdAt:
          type: string
          format: date-time
          description: Account creation timestamp (ISO 8601)
        updatedAt:
          type: string
          format: date-time
          description: Last update timestamp (ISO 8601)
      required:
        - userId
        - email
        - createdAt
      example:
        userId: 550e8400-e29b-41d4-a716-446655440000
        email: john@example.com
        firstName: John
        lastName: Doe
        createdAt: "2024-01-15T10:30:00Z"
        updatedAt: "2024-01-16T14:22:00Z"

    Error:
      type: object
      properties:
        code:
          type: string
          enum:
            - INVALID_REQUEST
            - UNAUTHORIZED
            - FORBIDDEN
            - NOT_FOUND
            - INTERNAL_ERROR
          description: Machine-readable error code
        message:
          type: string
          description: Human-readable error message
        statusCode:
          type: integer
          description: HTTP status code
        details:
          type: object
          nullable: true
          description: Additional error context (optional)
      required:
        - code
        - message
        - statusCode
      example:
        code: INVALID_REQUEST
        message: Email field is required
        statusCode: 400
        details:
          field: email
          reason: missing required field

# Define all paths and operations here
paths:
  /login:
    post:
      summary: User login
      description: Authenticate user with email and password. Returns JWT tokens.
      operationId: loginUser
      tags:
        - Authentication
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                email:
                  type: string
                  format: email
                  description: User email
                password:
                  type: string
                  format: password
                  description: User password (min 12 chars)
              required:
                - email
                - password
            example:
              email: john@example.com
              password: MySecurePass123!
      responses:
        '200':
          description: Login successful. Returns JWT tokens.
          content:
            application/json:
              schema:
                type: object
                properties:
                  idToken:
                    type: string
                    description: JWT id_token for API authorization
                  accessToken:
                    type: string
                    description: JWT access_token for resource access
                  expiresIn:
                    type: integer
                    description: Token expiration time in seconds
                required:
                  - idToken
                  - accessToken
                  - expiresIn
              example:
                idToken: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
                accessToken: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
                expiresIn: 3600
        '401':
          description: Invalid credentials
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/Error'
              example:
                code: UNAUTHORIZED
                message: Invalid email or password
                statusCode: 401

  /users:
    post:
      summary: Create a new user
      description: Create a new user account (Cognito authentication required).
      operationId: createUser
      tags:
        - Users
      security:
        - CognitoAuth: []
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                email:
                  type: string
                  format: email
                firstName:
                  type: string
                lastName:
                  type: string
              required:
                - email
                - firstName
                - lastName
      responses:
        '201':
          description: User created successfully
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/User'
        '400':
          description: Invalid request body
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/Error'
        '401':
          description: Unauthorized (invalid or missing token)
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/Error'

  /users/{userId}:
    get:
      summary: Get user by ID
      description: Retrieve user details by user ID (Cognito authentication required).
      operationId: getUser
      tags:
        - Users
      security:
        - CognitoAuth: []
      parameters:
        - name: userId
          in: path
          required: true
          schema:
            type: string
            format: uuid
          description: User ID (UUID format)
      responses:
        '200':
          description: User found
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/User'
        '404':
          description: User not found
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/Error'
        '401':
          description: Unauthorized
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/Error'

    put:
      summary: Update user
      description: Update user details (Cognito authentication required).
      operationId: updateUser
      tags:
        - Users
      security:
        - CognitoAuth: []
      parameters:
        - name: userId
          in: path
          required: true
          schema:
            type: string
            format: uuid
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                firstName:
                  type: string
                lastName:
                  type: string
      responses:
        '200':
          description: User updated successfully
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/User'
        '404':
          description: User not found
        '401':
          description: Unauthorized
```

### 3.2 Multi-File Specs (Optional)

For larger APIs, split schemas and responses into separate files:

**openapi.yaml (root file):**
```yaml
openapi: 3.0.3
info:
  title: Large Project API
  version: 2.0.0
servers:
  - url: https://api.example.com

components:
  schemas:
    User:
      $ref: 'components/schemas/User.yaml'
    Error:
      $ref: 'components/schemas/Error.yaml'

  responses:
    UserResponse:
      $ref: 'components/responses/UserResponse.yaml'
    ErrorResponse:
      $ref: 'components/responses/ErrorResponse.yaml'

paths:
  /users:
    post:
      requestBody:
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/User'
```

**components/schemas/User.yaml:**
```yaml
type: object
properties:
  userId:
    type: string
    format: uuid
  email:
    type: string
    format: email
required:
  - userId
  - email
```

---

## 4. README.md Template

The `src/<project>/specs/README.md` is the human-facing API documentation. It must include sections for overview, authentication, endpoints, examples, and flow diagrams.

### 4.1 Required Sections

```markdown
# <Project> API Specification

This directory contains the OpenAPI 3.0+ specification for the <project> API.

## Overview

- **Service**: <Project name>
- **Base URL (Production)**: `https://<domain>/api`
- **Base URL (Local)**: `http://localhost.ministack.cloud:4566/restapis/<api-id>/prod/_user_request_`
- **API Version**: `1.0.0`
- **OpenAPI Version**: `3.0.3`

## Authentication

All protected endpoints require **Cognito JWT Bearer token** authentication.

### Getting a Token

1. Call `POST /login` with email and password
2. Receive `idToken` and `accessToken` in response
3. Include `idToken` in all protected endpoint requests

### Token Format

```bash
Authorization: Bearer <idToken>
```

### Example: Login and Get Token

\`\`\`bash
# 1. Login
curl -X POST https://<domain>/api/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "password": "SecurePass123!"
  }'

# Response:
{
  "idToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "expiresIn": 3600
}

# 2. Use token for protected endpoint
curl -X GET https://<domain>/api/users/550e8400-e29b-41d4-a716-446655440000 \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
\`\`\`

## API Endpoints

### Public Endpoints

| Method | Path | Description |
|--------|------|-------------|
| POST | `/login` | User login (returns JWT tokens) |

### Protected Endpoints (Cognito Auth Required)

| Method | Path | Description |
|--------|------|-------------|
| GET | `/users/{userId}` | Get user details |
| POST | `/users` | Create new user |
| PUT | `/users/{userId}` | Update user |
| DELETE | `/users/{userId}` | Delete user |

## Error Handling

All error responses follow this standardized format:

\`\`\`json
{
  "code": "ERROR_CODE",
  "message": "Human-readable error message",
  "statusCode": 400,
  "details": {
    "field": "fieldName",
    "reason": "validation error reason"
  }
}
\`\`\`

### Common Error Codes

| Code | HTTP Status | Description |
|------|-------------|-------------|
| `INVALID_REQUEST` | 400 | Missing or invalid request parameters |
| `UNAUTHORIZED` | 401 | Invalid or missing authentication token |
| `FORBIDDEN` | 403 | Authenticated but insufficient permissions |
| `NOT_FOUND` | 404 | Resource not found |
| `CONFLICT` | 409 | Resource already exists (duplicate) |
| `INTERNAL_ERROR` | 500 | Server error |

## Request/Response Examples

### Example 1: Create User (POST /users)

**Prerequisites**: Must have valid Cognito JWT token

**Request:**
\`\`\`bash
curl -X POST https://<domain>/api/users \
  -H "Authorization: Bearer <idToken>" \
  -H "Content-Type: application/json" \
  -d '{
    "email": "jane.doe@example.com",
    "firstName": "Jane",
    "lastName": "Doe"
  }'
\`\`\`

**Response (201 Created):**
\`\`\`json
{
  "userId": "f47ac10b-58cc-4372-a567-0e02b2c3d479",
  "email": "jane.doe@example.com",
  "firstName": "Jane",
  "lastName": "Doe",
  "createdAt": "2024-01-15T10:30:00Z",
  "updatedAt": "2024-01-15T10:30:00Z"
}
\`\`\`

### Example 2: Get User (GET /users/{userId})

**Request:**
\`\`\`bash
curl -X GET https://<domain>/api/users/f47ac10b-58cc-4372-a567-0e02b2c3d479 \
  -H "Authorization: Bearer <idToken>"
\`\`\`

**Response (200 OK):**
\`\`\`json
{
  "userId": "f47ac10b-58cc-4372-a567-0e02b2c3d479",
  "email": "jane.doe@example.com",
  "firstName": "Jane",
  "lastName": "Doe",
  "createdAt": "2024-01-15T10:30:00Z",
  "updatedAt": "2024-01-15T10:30:00Z"
}
\`\`\`

### Example 3: Error Response (401 Unauthorized)

**Request (missing token):**
\`\`\`bash
curl -X GET https://<domain>/api/users/f47ac10b-58cc-4372-a567-0e02b2c3d479
\`\`\`

**Response (401):**
\`\`\`json
{
  "code": "UNAUTHORIZED",
  "message": "Missing or invalid Authorization header",
  "statusCode": 401
}
\`\`\`

## API Flow Diagram

The following Mermaid diagram illustrates the complete authentication and request flow:

\`\`\`mermaid
sequenceDiagram
    participant Client
    participant APIGateway as API Gateway
    participant CognitoAuth as Cognito<br/>(Authorizer)
    participant LoginLambda as Login Lambda
    participant UserLambda as User Lambda
    participant CognitoService as Cognito Service

    rect rgb(200, 220, 255)
    note over Client,CognitoService: Step 1: Login Flow (Unauthenticated)
    Client->>APIGateway: POST /login<br/>{email, password}
    APIGateway->>LoginLambda: Invoke login handler
    LoginLambda->>CognitoService: AuthenticateUser()
    CognitoService->>LoginLambda: JWT tokens<br/>(idToken, accessToken)
    LoginLambda->>Client: Return tokens (200)
    end

    rect rgb(200, 255, 220)
    note over Client,CognitoService: Step 2: Protected Endpoint (Authenticated)
    Client->>APIGateway: GET /users/{userId}<br/>Header: Bearer <idToken>
    APIGateway->>CognitoAuth: Validate token
    CognitoAuth->>CognitoAuth: Verify JWT signature
    CognitoAuth->>APIGateway: ✓ Token valid
    APIGateway->>UserLambda: Invoke user handler
    UserLambda->>UserLambda: Query user from database
    UserLambda->>Client: Return user data (200)
    end

    rect rgb(255, 220, 200)
    note over Client,CognitoService: Step 3: Unauthorized Access
    Client->>APIGateway: GET /users/{userId}<br/>No Authorization header
    APIGateway->>CognitoAuth: Validate token
    CognitoAuth->>APIGateway: ✗ Token missing
    APIGateway->>Client: Return 401 Unauthorized
    end
\`\`\`

**Flow explanation:**
1. **Login Phase**: Client sends email/password → Lambda authenticates via Cognito → returns JWT tokens
2. **Protected Request Phase**: Client sends request with Bearer token → API Gateway validates token via Cognito authorizer → Lambda processes request
3. **Unauthorized Phase**: Missing token → API Gateway rejects with 401 Unauthorized

## Specification Details

- **OpenAPI Definition**: [`openapi.yaml`](./openapi.yaml)
- **Format**: YAML (human-readable) or JSON (machine-readable)
- **Validation Tools**:
  - [Swagger Editor](https://editor.swagger.io/)
  - [OpenAPI Validator](https://www.ibm.com/watson/openapi-validator/)
  - [Postman](https://www.postman.com/) (import OpenAPI specs directly)

## Updating This Documentation

When API changes occur:
1. Update endpoint definitions in `openapi.yaml`
2. Update endpoint table in this README
3. Add new `curl` examples for new endpoints
4. Update Mermaid flow diagram if authentication logic changes
5. Test examples against live API before committing

## Related Skills & Rules

- See [`devops-reference-implementation-notes.skill.md`](../devops-reference-implementation-notes.skill.md) for CDK stack naming conventions
- See [`lambda-nodejs.skill.md`](../lambda-nodejs.skill.md) for Node.js Lambda structure
- See [`lambda-go.skill.md`](../lambda-go.skill.md) for Go Lambda structure
- See [Senior Prompt Engineer Profile](../../profiles/prompt-engineer/prompt-engineer.profile.md) for OpenAPI spec ownership and requirements
\`\`\`

---

## 5. Validation Algorithm

Execute this workflow to validate all OpenAPI specifications:

### 5.1 Pre-Commit Validation

```bash
# 1. Validate YAML syntax
cd src/specs
yamllint openapi.yaml

# 2. Validate against OpenAPI 3.0.3 schema
# Use an online validator: https://www.ibm.com/watson/openapi-validator/
# Or install locally: npm install -g swagger-cli
swagger-cli validate openapi.yaml

# 3. Check for common issues
# - All paths have at least one operation (GET, POST, etc.)
# - All operations have responses defined
# - All security references match defined securitySchemes
# - All $ref paths are valid and reachable
# - All examples match their corresponding schemas
```

### 5.2 OpenAPI-to-Postman Sync

Export the spec to Postman for runtime testing:

```bash
# Method 1: Direct import via Postman UI
# 1. Open Postman
# 2. Click "Import" → "File" → select openapi.yaml
# 3. Postman auto-generates collection from spec

# Method 2: CLI import (Postman Pro)
postman-collection-cli export src/specs/openapi.yaml --format=collection > postman-collection.json
postman import postman-collection.json
```

### 5.3 Schema Consistency Check

```bash
# Ensure all schemas are referenced and used
# Check for orphaned or unused schema definitions
cd src/specs
grep -r "^\s*\$ref:" . | grep -v node_modules
```

---

## 6. Mermaid Diagram Patterns

When adding flow diagrams to `README.md` or specifications, use these Mermaid patterns.
Follow [`mermaid-diagrams.skill.md`](./mermaid-diagrams.skill.md) for writing rules and the
mandatory validation gate — every touched file must pass
`node scripts/validateMdMermaid.mjs <file.md>` with exit 0 before delivery:

### 6.1 Authentication Flow (Sequence Diagram)

```mermaid
sequenceDiagram
    participant Client
    participant API as API Gateway
    participant Auth as Cognito<br/>(Authorizer)
    participant Lambda

    Client->>API: POST /login {credentials}
    API->>Lambda: Invoke login handler
    Lambda->>Auth: Authenticate with Cognito
    Auth->>Lambda: Return JWT token
    Lambda->>Client: Return token
    
    Client->>API: GET /resource<br/>Bearer: token
    API->>Auth: Validate token
    Auth->>API: ✓ Valid
    API->>Lambda: Invoke resource handler
    Lambda->>Client: Return data
```

### 6.2 Request/Response Flow (Graph)

```mermaid
graph LR
    A["Client<br/>(Browser/CLI)"] -->|1. POST /login| B["API Gateway"]
    B -->|2. Invoke| C["Login Lambda"]
    C -->|3. Authenticate| D["Cognito<br/>User Pool"]
    D -->|4. Token| C
    C -->|5. Return| B
    B -->|6. JWT Token| A
    A -->|7. GET /users<br/>with Bearer| B
    B -->|8. Validate Token| E["Cognito<br/>Authorizer"]
    E -->|9. ✓ Valid| B
    B -->|10. Invoke| F["User Lambda"]
    F -->|11. Return Data| A
```

### 6.3 Error Handling Flow (Graph)

```mermaid
graph TD
    A["Incoming Request"] --> B{Valid<br/>Authorization<br/>Header?}
    B -->|No| C["Return 401<br/>Unauthorized"]
    B -->|Yes| D{Token<br/>Valid?}
    D -->|No| E["Return 401<br/>Invalid Token"]
    D -->|Yes| F{Authorized<br/>for Resource?}
    F -->|No| G["Return 403<br/>Forbidden"]
    F -->|Yes| H{Valid<br/>Request Body?}
    H -->|No| I["Return 400<br/>Bad Request"]
    H -->|Yes| J["Invoke Lambda"]
    J --> K{Lambda<br/>Success?}
    K -->|Yes| L["Return 200 OK<br/>with data"]
    K -->|No| M["Return 500<br/>Internal Error"]
```

---

## 7. Curl Examples (Mandatory)

Every endpoint in `README.md` must include at least **one working `curl` example** showing:
- HTTP method
- Full URL path
- Required headers (Authorization, Content-Type)
- Sample request body (if applicable)
- Expected response

### 7.1 Example Template

```bash
# Endpoint description
curl -X <METHOD> https://<domain>/api<path> \
  -H "Authorization: Bearer <token>" \
  -H "Content-Type: application/json" \
  -d '{
    "field1": "value1",
    "field2": "value2"
  }'

# Expected response
# HTTP 200 OK
# {
#   "result": "value"
# }
```

### 7.2 Public Endpoint Example (No Auth)

```bash
# Login (public, no token required)
curl -X POST https://<domain>/api/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "password": "MyPassword123!"
  }'
```

### 7.3 Protected Endpoint Example (With Auth)

```bash
# Get user (protected, requires Bearer token)
curl -X GET https://<domain>/api/users/550e8400-e29b-41d4-a716-446655440000 \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
```

### 7.4 Error Example

```bash
# Missing required field
curl -X POST https://<domain>/api/users \
  -H "Authorization: Bearer <token>" \
  -H "Content-Type: application/json" \
  -d '{ "firstName": "John" }'

# Response: HTTP 400 Bad Request
# {
#   "code": "INVALID_REQUEST",
#   "message": "lastName field is required",
#   "statusCode": 400
# }
```

---

## 8. Maintenance & Sync Workflow

### 8.1 When Lambda Functions Change

**Trigger**: Any change to Lambda handlers or API Gateway routes

**Action sequence:**
1. **Update Lambda function** in `src/<project>/lambdas/`
2. **Test locally** with MiniStack
3. **Update openapi.yaml**:
   - Add/modify path
   - Update request body schema
   - Update response schema
   - Update security requirements
4. **Update README.md**:
   - Update endpoint table
   - Add/update `curl` example
   - Update flow diagram if auth changes
5. **Validate spec** against OpenAPI 3.0.3 schema
6. **Commit** with message: `api: update specs for <Lambda name>`

### 8.2 Version Management

```yaml
# Increment version in openapi.yaml
info:
  title: <Project> API
  version: 1.0.0          # Major.Minor.Patch (Semantic Versioning)
```

- **Patch** (1.0.**1**): Bug fixes, documentation updates, no breaking changes
- **Minor** (1.**1**.0): New endpoints, non-breaking schema changes
- **Major** (**2**.0.0): Breaking changes (endpoint removal, required field changes)

### 8.3 Deployment Checklist

Before deploying to production:

- [ ] All new endpoints have OpenAPI definitions
- [ ] All request/response schemas match Lambda implementation
- [ ] All security schemes match API Gateway authorizers
- [ ] All `curl` examples are tested and working
- [ ] Mermaid diagrams pass `node scripts/validateMdMermaid.mjs <file.md>` with exit 0
- [ ] README.md endpoint tables are up-to-date
- [ ] Error codes in spec match Lambda error handling
- [ ] No orphaned or unused schema definitions
- [ ] Version number incremented in `info.version`

---

## 9. Best Practices

### 9.1 Schema Design

- **Use descriptive names**: `User`, `LoginRequest`, `ErrorResponse` (not `Data`, `Payload`)
- **Require critical fields**: Mark `userId`, `email`, timestamps as required
- **Include examples**: Every schema should have an `example` field
- **Use format validators**: `format: email`, `format: uuid`, `format: date-time`
- **Document with descriptions**: Every field should have a `description`

### 9.2 Endpoint Design

- **Use HTTP semantics**: GET (retrieve), POST (create), PUT/PATCH (update), DELETE (remove)
- **Use appropriate status codes**:
  - 200 OK, 201 Created, 204 No Content (success)
  - 400 Bad Request, 401 Unauthorized, 403 Forbidden, 404 Not Found (client error)
  - 500 Internal Server Error (server error)
- **Consistent error format**: Always use the Error schema
- **Path conventions**: Use plural nouns (`/users`, not `/user`)
- **Immutable IDs**: User ID should never change

### 9.3 Documentation

- **Keep README synchronized**: Update whenever OpenAPI spec changes
- **Use Mermaid, not ASCII**: All diagrams in Mermaid (never ASCII art)
- **Provide curl examples**: At least one per endpoint
- **Explain authentication**: Show token format and usage
- **List error codes**: Map codes to HTTP status and descriptions
- **Link to resources**: Reference related skills and templates

### 9.4 For AI Agents

- **Always validate before committing**: Use online OpenAPI validator
- **Check file references**: Ensure all `$ref` paths exist and are reachable
- **Test curl examples**: Run against local MiniStack before finalizing
- **Maintain consistency**: Naming, format, and style should match existing endpoints
- **Keep specs DRY**: Reuse schemas and responses instead of duplicating
- **Mermaid validation**: Validate diagrams with `node scripts/validateMdMermaid.mjs <file.md>` (exit 0 required) per [`mermaid-diagrams.skill.md` §4](./mermaid-diagrams.skill.md) before finalizing

---

## 10. Tools & Resources

### 10.1 OpenAPI Validators

| Tool | Type | URL |
|---|---|---|
| Swagger Editor | Online IDE | https://editor.swagger.io/ |
| OpenAPI Validator | Online Validator | https://www.ibm.com/watson/openapi-validator/ |
| Postman | Import & Test | https://www.postman.com/ |
| prism | Mock Server | https://stoplight.io/prism |
| OpenAPI Inspector | Browser Extension | Chrome Web Store |

### 10.2 Schema Generation

Generate OpenAPI specs from existing APIs:

```bash
# From Postman collection
postman export <collection-file> --format yaml > openapi.yaml

# From Express.js app
npm install swagger-jsdoc
# Document routes with JSDoc, generate spec

# From AWS CDK (manual)
# Document Lambda routes, manually create openapi.yaml
```

### 10.3 Related Files

| File | Purpose |
|---|---|
| [archref-2_0.skill.md](./archref-2_0.skill.md) | Project initialization (includes specs setup) |
| [lambda-nodejs.skill.md](./lambda-nodejs.skill.md) | Node.js Lambda structure |
| [lambda-go.skill.md](./lambda-go.skill.md) | Go Lambda structure |
| [prompt-engineer.profile.md](../profiles/prompt-engineer/prompt-engineer.profile.md) | API spec ownership & requirements |

---

## Execution Summary

**When initiating a new project:**
1. Create `src/<project>/specs/` directory
2. Create `openapi.yaml` using the template in §3.1
3. Create `README.md` using the template in §4.1
4. Validate against OpenAPI 3.0.3 schema (§5)
5. Test curl examples against live API (§7)

**When updating an existing project:**
1. Modify Lambda function in `src/<project>/lambdas/`
2. Update corresponding path/schema in `openapi.yaml` (§3)
3. Update README.md with new examples (§4)
4. Validate and test (§5–7)
5. Commit with `api: update specs` message

**For AI Agents:**
- Always execute validation step before considering specs complete
- Use Mermaid for all diagrams (never ASCII art)
- Provide working curl examples for every endpoint
- Keep specs synchronized with Lambda implementations
- Treat OpenAPI spec as a living document—update it every time the API changes

