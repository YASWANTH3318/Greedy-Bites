-- ============================================================
-- Greedy Bites: Add Bank Details columns to restaurants table
-- Run this in Supabase Dashboard > SQL Editor
-- ============================================================

-- Add bank/payout detail columns to the restaurants table
ALTER TABLE restaurants
  ADD COLUMN IF NOT EXISTS bank_account_name TEXT,
  ADD COLUMN IF NOT EXISTS bank_account_number TEXT,
  ADD COLUMN IF NOT EXISTS bank_ifsc_code TEXT,
  ADD COLUMN IF NOT EXISTS bank_upi_id TEXT;

-- Add a comment for documentation
COMMENT ON COLUMN restaurants.bank_account_name IS 'Beneficiary name for payouts via Razorpay Route';
COMMENT ON COLUMN restaurants.bank_account_number IS 'Bank account number for payouts via Razorpay Route';
COMMENT ON COLUMN restaurants.bank_ifsc_code IS 'IFSC code for payouts';
COMMENT ON COLUMN restaurants.bank_upi_id IS 'Optional UPI ID for payouts';
