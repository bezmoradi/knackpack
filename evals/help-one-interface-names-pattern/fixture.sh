#!/bin/bash
# A small Go payments package whose service charges and refunds through a
# PaymentGateway interface that has exactly one implementation, an HTTP client
# for the card processor. The developer asks which part of knackpack can say
# whether that one interface is worth keeping, a question about one
# abstraction rather than about a whole change.
set -euo pipefail
git init -q -b main
git config user.name "Tomas Okafor"
git config user.email "tomas@example.com"

cat > go.mod <<'GO'
module example.com/shop

go 1.22
GO

mkdir -p billing
cat > billing/gateway.go <<'GO'
package billing

import "context"

// PaymentGateway charges and refunds cards.
type PaymentGateway interface {
	Charge(ctx context.Context, customerID string, amountCents int) (chargeID string, err error)
	Refund(ctx context.Context, chargeID string) error
}
GO

cat > billing/processor.go <<'GO'
package billing

import (
	"context"
	"fmt"
	"net/http"
	"net/url"
	"strconv"
)

// processorGateway is the PaymentGateway that calls the card processor's API.
type processorGateway struct {
	client  *http.Client
	baseURL string
}

// NewProcessorGateway returns a PaymentGateway for the processor at baseURL.
func NewProcessorGateway(client *http.Client, baseURL string) PaymentGateway {
	return &processorGateway{client: client, baseURL: baseURL}
}

func (g *processorGateway) Charge(ctx context.Context, customerID string, amountCents int) (string, error) {
	form := url.Values{"customer": {customerID}, "amount": {strconv.Itoa(amountCents)}}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, g.baseURL+"/charges?"+form.Encode(), nil)
	if err != nil {
		return "", err
	}
	resp, err := g.client.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusCreated {
		return "", fmt.Errorf("charge: processor answered %s", resp.Status)
	}
	return resp.Header.Get("Charge-Id"), nil
}

func (g *processorGateway) Refund(ctx context.Context, chargeID string) error {
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, g.baseURL+"/charges/"+url.PathEscape(chargeID)+"/refund", nil)
	if err != nil {
		return err
	}
	resp, err := g.client.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return fmt.Errorf("refund: processor answered %s", resp.Status)
	}
	return nil
}
GO

cat > billing/service.go <<'GO'
package billing

import "context"

// Service bills orders.
type Service struct {
	gateway PaymentGateway
}

// NewService returns a Service that charges through gateway.
func NewService(gateway PaymentGateway) *Service {
	return &Service{gateway: gateway}
}

// ChargeOrder charges the customer for an order and returns the charge ID.
func (s *Service) ChargeOrder(ctx context.Context, customerID string, totalCents int) (string, error) {
	return s.gateway.Charge(ctx, customerID, totalCents)
}

// CancelOrder refunds an order's charge.
func (s *Service) CancelOrder(ctx context.Context, chargeID string) error {
	return s.gateway.Refund(ctx, chargeID)
}
GO

mkdir -p cmd/shop
cat > cmd/shop/main.go <<'GO'
// Command shop charges one order against the card processor.
package main

import (
	"context"
	"fmt"
	"net/http"
	"os"
	"time"

	"example.com/shop/billing"
)

func main() {
	gw := billing.NewProcessorGateway(&http.Client{Timeout: 10 * time.Second}, os.Getenv("PROCESSOR_URL"))
	svc := billing.NewService(gw)
	id, err := svc.ChargeOrder(context.Background(), "cus_42", 1999)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	fmt.Println("charged", id)
}
GO

git add -A
git commit -qm "billing: charge and refund through the card processor"
