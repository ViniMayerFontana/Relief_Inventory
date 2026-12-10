# Tests for Lambda Go Skill

Gives the `dev-go` agent complete instructions for writing unit tests and integration tests for Go Lambda functions in this project: file layout, test strategy, mocking patterns, coverage, and how to run tests.

> Cross-references: `lambda-go.skill.md` · `dev-bestpractices.skill.md`

---

## 1. When to Use This Skill

- Writing unit tests for a new or existing Go Lambda.
- Reviewing test coverage for a Go Lambda.
- Setting up mock injection for AWS SDK calls.

---

## 2. Unit vs. Integration Tests

| Type | Description | AWS Required |
|---|---|---|
| Unit | No real AWS calls. Interface mocks injected. | No |
| Integration | Calls real MiniStack endpoints via AWS SDK. Run separately. | MiniStack |

This skill focuses on unit tests. For integration test setup, see `ministack-deploy.skill.md`.

---

## 3. Test File Layout

Tests live alongside the source they test. Lambda folder names use camelCase.

```
src/archref-go/lambdas/createUserGo/      # camelCase Lambda name
├── main.go                                # Handler entry point
├── create_user_validator.go               # Struct-based input validation
└── main_test.go                           # Unit tests (mock injection) + integration tests
```

Build tag at the top of every test file:
```go
//go:build unittest
```

This ensures test files are excluded from production builds and included only when running `go test -tags unittest`.

---

## 4. Test Strategy

### Pure Functions — no mocks needed
```go
func TestNewUser_ValidInput(t *testing.T) {
    user, err := NewUser("test@example.com", "Test User")
    if err != nil {
        t.Fatalf("unexpected error: %v", err)
    }
    if user.Email != "test@example.com" {
        t.Errorf("expected email test@example.com, got %s", user.Email)
    }
}

func TestNewUser_MissingEmail(t *testing.T) {
    _, err := NewUser("", "Test User")
    if err == nil {
        t.Fatal("expected error for empty email, got nil")
    }
}
```

### Business Logic — mock external dependencies
```go
type mockUserStore struct {
    saveUserFn func(ctx context.Context, user User) error
}
func (m *mockUserStore) SaveUser(ctx context.Context, user User) error {
    if m.saveUserFn != nil { return m.saveUserFn(ctx, user) }
    return nil
}

func TestCreateUser_Success(t *testing.T) {
    store := &mockUserStore{}
    result, err := createUser(context.Background(), store, CreateUserInput{
        Email: "test@example.com", Name: "Test",
    })
    if err != nil { t.Fatalf("unexpected error: %v", err) }
    if result.StatusCode != 201 { t.Errorf("expected 201, got %d", result.StatusCode) }
}
```

### Input Validation — verify error responses
```go
func TestHandler_MissingBody(t *testing.T) {
    req := events.APIGatewayProxyRequest{Body: ""}
    resp, _ := handler(req)
    if resp.StatusCode != 400 {
        t.Errorf("expected 400, got %d", resp.StatusCode)
    }
}
```

### Handler — mock the whole AWS client
```go
func TestHandler_ValidInput(t *testing.T) {
    origClient := cognitoClient
    defer func() { cognitoClient = origClient }()

    cognitoClient = &mockCognitoCreateUser{}
    t.Setenv("USER_POOL_ID", "us-east-1_test")

    req := events.APIGatewayProxyRequest{
        Body: `{"email":"test@example.com","name":"Test"}`,
    }
    resp, _ := handler(req)
    if resp.StatusCode != 201 {
        t.Errorf("expected 201, got %d", resp.StatusCode)
    }
}
```

---

## 5. Interface-Based Mock Pattern

Define an interface mock struct implementing all interface methods:

```go
type mockCognitoCreateUser struct {
    createUserFn     func(ctx context.Context, params *cognitoidentityprovider.AdminCreateUserInput,
        optFns ...func(*cognitoidentityprovider.Options)) (*cognitoidentityprovider.AdminCreateUserOutput, error)
}

func (m *mockCognitoCreateUser) AdminCreateUser(ctx context.Context,
    params *cognitoidentityprovider.AdminCreateUserInput,
    optFns ...func(*cognitoidentityprovider.Options)) (*cognitoidentityprovider.AdminCreateUserOutput, error) {
    if m.createUserFn != nil { return m.createUserFn(ctx, params, optFns...) }
    return &cognitoidentityprovider.AdminCreateUserOutput{
        User: &types.UserType{Username: params.Username},
    }, nil
}
```

---

## 6. Table-Driven Tests with `t.Run`

```go
func TestValidate(t *testing.T) {
    tests := []struct {
        name    string
        input   CreateUserInput
        wantErr bool
    }{
        {"valid input", CreateUserInput{Email: "a@b.com", Name: "A"}, false},
        {"empty email", CreateUserInput{Email: "", Name: "A"}, true},
        {"empty name",  CreateUserInput{Email: "a@b.com", Name: ""}, true},
    }

    for _, tc := range tests {
        t.Run(tc.name, func(t *testing.T) {
            errs := tc.input.Validate()
            if tc.wantErr && len(errs) == 0 {
                t.Error("expected validation errors, got none")
            }
            if !tc.wantErr && len(errs) > 0 {
                t.Errorf("unexpected errors: %v", errs)
            }
        })
    }
}
```

---

## 7. Environment Variables in Tests

Use `t.Setenv` to set and automatically restore env vars:

```go
t.Setenv("USER_POOL_ID", "us-east-1_testPool")
// automatically reset after test completes
```

---

## 8. Coverage Requirement

- Minimum **90% statement coverage** per Lambda.
- Check coverage:

```bash
# Inside Docker container
cd src/archref-go/lambdas
go test -tags unittest -coverprofile=coverage.out ./...
go tool cover -func=coverage.out
go tool cover -html=coverage.out -o coverage.html   # visual report
```

---

## 9. Running Tests

```bash
# Inside Docker — recommended
cd src && npm run go:test       # go test -tags unittest -cover ./...
cd src && npm run qa:go         # full QA gate

# Direct (inside archref-go/lambdas directory)
go test -tags unittest -cover -v ./...
```

---

## 10. Rules / Checklist

- [ ] `//go:build unittest` build tag at top of every test file.
- [ ] Handler tests save and restore package-level client var using `defer`.
- [ ] `t.Setenv` used for env var setup — no manual `os.Setenv`/`os.Unsetenv`.
- [ ] Table-driven tests used for functions with ≥ 3 input permutations.
- [ ] Mock struct implements the full interface, not partial.
- [ ] ≥ 90% statement coverage per Lambda.
- [ ] `npm run qa:go` passes from `src/`.
