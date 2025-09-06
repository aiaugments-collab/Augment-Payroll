-- =====================================================
-- Augment Payroll - Minimal Schema (For Quick Testing)
-- =====================================================
-- This is a simplified version based on the original project
-- Apply this first if you want to test basic functionality
-- =====================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Users table (matches original project structure)
CREATE TABLE IF NOT EXISTS public.users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email VARCHAR(255) UNIQUE NOT NULL,
    password VARCHAR(255), -- For compatibility with original auth
    role VARCHAR(50) DEFAULT 'admin' CHECK (role IN ('admin', 'user', 'accountant')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Businesses table (one-to-one with users as per original)
CREATE TABLE IF NOT EXISTS public.businesses (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    owner_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Transactions table (matches original structure)
CREATE TABLE IF NOT EXISTS public.transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
    business_id UUID REFERENCES public.businesses(id) ON DELETE SET NULL,
    amount DECIMAL(15,2) NOT NULL,
    category VARCHAR(255) NOT NULL,
    transaction_type VARCHAR(50) CHECK (transaction_type IN ('income', 'expense')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tax filings table (matches original structure)
CREATE TABLE IF NOT EXISTS public.tax_filings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    filing_type VARCHAR(50) CHECK (filing_type IN ('ITR-1', 'ITR-2', 'GST')),
    status VARCHAR(50) CHECK (status IN ('pending', 'submitted', 'approved')),
    submitted_at TIMESTAMP
);

-- Metadata table (matches original structure)
CREATE TABLE IF NOT EXISTS public.metadata (
    id UUID PRIMARY KEY REFERENCES public.tax_filings(id),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    url VARCHAR(255) NOT NULL
);

-- Basic indexes
CREATE INDEX IF NOT EXISTS idx_users_email ON public.users(email);
CREATE INDEX IF NOT EXISTS idx_businesses_owner ON public.businesses(owner_id);
CREATE INDEX IF NOT EXISTS idx_transactions_user ON public.transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_transactions_business ON public.transactions(business_id);
CREATE INDEX IF NOT EXISTS idx_tax_filings_user ON public.tax_filings(user_id);

-- Enable RLS (basic setup)
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.businesses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tax_filings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.metadata ENABLE ROW LEVEL SECURITY;

-- Basic RLS policies
CREATE POLICY "Users can view own data" ON public.users
    FOR ALL USING (auth.uid() = id);

CREATE POLICY "Business owners can manage businesses" ON public.businesses
    FOR ALL USING (auth.uid() = owner_id);

CREATE POLICY "Users can manage own transactions" ON public.transactions
    FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage own tax filings" ON public.tax_filings
    FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage own metadata" ON public.metadata
    FOR ALL USING (auth.uid() = user_id);

-- Success message
DO $$
BEGIN
    RAISE NOTICE 'Minimal Augment Payroll schema created successfully!';
    RAISE NOTICE 'You can now test basic functionality and upgrade to complete_schema.sql later.';
END $$;
