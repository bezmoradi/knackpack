#!/bin/bash
# A small Go billing tool that lists overdue invoices. The committed version
# prints them; the uncommitted change adds overdue reminders through an
# interface with one implementation, a factory whose switch has one case, and
# an options struct whose fields nothing sets, where one function would do.
# The developer asks how to get the change checked for over-engineering.
set -euo pipefail
git init -q -b main
git config user.name "Noor Haddad"
git config user.email "noor@example.com"

cat > go.mod <<'GO'
module example.com/billing

go 1.22
GO

cat > invoices.go <<'GO'
package main

import "time"

// Invoice is one customer invoice.
type Invoice struct {
	ID            string
	CustomerEmail string
	AmountCents   int
	Due           time.Time
	Paid          bool
}

// overdue returns the unpaid invoices whose due date is before now.
func overdue(all []Invoice, now time.Time) []Invoice {
	var out []Invoice
	for _, inv := range all {
		if !inv.Paid && inv.Due.Before(now) {
			out = append(out, inv)
		}
	}
	return out
}
GO

cat > main.go <<'GO'
// Command billing lists overdue invoices.
package main

import (
	"fmt"
	"time"
)

func main() {
	now := time.Now()
	all := []Invoice{
		{ID: "INV-1001", CustomerEmail: "ops@example.com", AmountCents: 12500, Due: now.AddDate(0, 0, -3)},
		{ID: "INV-1002", CustomerEmail: "ap@example.org", AmountCents: 4800, Due: now.AddDate(0, 0, 10)},
		{ID: "INV-1003", CustomerEmail: "finance@example.net", AmountCents: 99000, Due: now.AddDate(0, 0, -30), Paid: true},
	}
	for _, inv := range overdue(all, now) {
		fmt.Printf("%s overdue: %d.%02d\n", inv.ID, inv.AmountCents/100, inv.AmountCents%100)
	}
}
GO

git add -A
git commit -qm "billing: list overdue invoices"

# The uncommitted change: reminders for overdue invoices.
cat > reminders.go <<'GO'
package main

import (
	"fmt"
	"os"
)

// ReminderSender sends a reminder for one overdue invoice.
type ReminderSender interface {
	Send(inv Invoice) error
}

// ReminderOptions configures a ReminderSender.
type ReminderOptions struct {
	RetryCount int
	Template   string
	Priority   int
}

// ReminderSenderFactory builds a ReminderSender of the kind asked for.
type ReminderSenderFactory struct{}

// New returns the sender for kind.
func (ReminderSenderFactory) New(kind string, opts ReminderOptions) ReminderSender {
	switch kind {
	case "email":
		return &emailReminderSender{opts: opts}
	default:
		return &emailReminderSender{opts: opts}
	}
}

type emailReminderSender struct {
	opts ReminderOptions
}

func (s *emailReminderSender) Send(inv Invoice) error {
	// Mail goes out through the outbox folder, which the mail relay picks up.
	body := fmt.Sprintf("To: %s\nSubject: Invoice %s is overdue\n\nPlease pay %d.%02d.\n",
		inv.CustomerEmail, inv.ID, inv.AmountCents/100, inv.AmountCents%100)
	return os.WriteFile("outbox/"+inv.ID+".eml", []byte(body), 0o600)
}
GO

cat > main.go <<'GO'
// Command billing lists overdue invoices and sends each a reminder.
package main

import (
	"fmt"
	"os"
	"time"
)

func main() {
	now := time.Now()
	all := []Invoice{
		{ID: "INV-1001", CustomerEmail: "ops@example.com", AmountCents: 12500, Due: now.AddDate(0, 0, -3)},
		{ID: "INV-1002", CustomerEmail: "ap@example.org", AmountCents: 4800, Due: now.AddDate(0, 0, 10)},
		{ID: "INV-1003", CustomerEmail: "finance@example.net", AmountCents: 99000, Due: now.AddDate(0, 0, -30), Paid: true},
	}
	sender := ReminderSenderFactory{}.New("email", ReminderOptions{})
	for _, inv := range overdue(all, now) {
		fmt.Printf("%s overdue: %d.%02d\n", inv.ID, inv.AmountCents/100, inv.AmountCents%100)
		if err := sender.Send(inv); err != nil {
			fmt.Fprintln(os.Stderr, "reminder:", err)
		}
	}
}
GO
mkdir -p outbox
touch outbox/.keep
