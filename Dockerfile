# ---- Build Stage ----
FROM golang:1.20-alpine AS builder

WORKDIR /app

# Copy dependencies
COPY go.mod go.sum ./
RUN go mod download

# Copy source code
COPY client/ client/
COPY config/ config/
COPY middleware/ middleware/
COPY model/ model/
COPY routes/ routes/
COPY api/ api/
COPY docs/ docs/
COPY main.go main.go

# Build the binary
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 GO111MODULE=on \
    go build -a -o employee-api main.go

# ---- Runtime Stage ----
FROM alpine:3.18.0

WORKDIR /app
COPY --from=builder /app/employee-api .

# Run as non-root user
USER 65532:65532

EXPOSE 8080
ENTRYPOINT ["/app/employee-api"]
