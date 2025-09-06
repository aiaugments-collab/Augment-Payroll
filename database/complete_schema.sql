-- =====================================================
-- Augment Payroll - Complete Database Schema
-- =====================================================
-- This file contains the complete database schema for Augment Payroll
-- Apply this in Supabase Dashboard > SQL Editor
-- =====================================================

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- =====================================================
-- 1. USERS TABLE (Enhanced from original)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255), -- For custom auth (optional with Supabase Auth)
    full_name VARCHAR(255),
    phone VARCHAR(20),
    role VARCHAR(50) DEFAULT 'user' CHECK (role IN ('admin', 'user', 'accountant', 'hr')),
    is_active BOOLEAN DEFAULT true,
    email_verified BOOLEAN DEFAULT false,
    profile_image_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- 2. BUSINESSES TABLE (Multi-tenant support)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.businesses (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    owner_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    business_type VARCHAR(100), -- 'company', 'partnership', 'sole_proprietorship'
    registration_number VARCHAR(100),
    tax_id VARCHAR(100), -- GST number, PAN, etc.
    address JSONB, -- Flexible address storage
    contact_info JSONB, -- Phone, email, website
    settings JSONB DEFAULT '{}', -- Business-specific settings
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- 3. EMPLOYEES TABLE (For payroll management)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.employees (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    user_id UUID REFERENCES public.users(id) ON DELETE SET NULL, -- Optional link to user account
    employee_id VARCHAR(50) NOT NULL, -- Business-specific employee ID
    full_name VARCHAR(255) NOT NULL,
    email VARCHAR(255),
    phone VARCHAR(20),
    designation VARCHAR(100),
    department VARCHAR(100),
    hire_date DATE,
    salary_structure JSONB, -- Basic salary, allowances, etc.
    tax_info JSONB, -- PAN, tax deductions, etc.
    bank_details JSONB, -- Account number, IFSC, etc. (encrypted)
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(business_id, employee_id)
);

-- =====================================================
-- 4. PAYROLL RUNS TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS public.payroll_runs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    run_name VARCHAR(255) NOT NULL,
    pay_period_start DATE NOT NULL,
    pay_period_end DATE NOT NULL,
    pay_date DATE NOT NULL,
    status VARCHAR(50) DEFAULT 'draft' CHECK (status IN ('draft', 'processing', 'completed', 'cancelled')),
    total_gross_amount DECIMAL(15,2) DEFAULT 0,
    total_deductions DECIMAL(15,2) DEFAULT 0,
    total_net_amount DECIMAL(15,2) DEFAULT 0,
    processed_by UUID REFERENCES public.users(id),
    processed_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- 5. PAYSLIPS TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS public.payslips (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    payroll_run_id UUID NOT NULL REFERENCES public.payroll_runs(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES public.employees(id) ON DELETE CASCADE,
    gross_salary DECIMAL(15,2) NOT NULL,
    basic_salary DECIMAL(15,2),
    allowances JSONB, -- HRA, DA, etc.
    deductions JSONB, -- PF, ESI, TDS, etc.
    net_salary DECIMAL(15,2) NOT NULL,
    tax_deductions DECIMAL(15,2) DEFAULT 0,
    payslip_data JSONB, -- Complete payslip breakdown
    status VARCHAR(50) DEFAULT 'generated' CHECK (status IN ('generated', 'sent', 'acknowledged')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- 6. TRANSACTIONS TABLE (Enhanced from original)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    user_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
    employee_id UUID REFERENCES public.employees(id) ON DELETE SET NULL,
    payroll_run_id UUID REFERENCES public.payroll_runs(id) ON DELETE SET NULL,
    transaction_type VARCHAR(50) NOT NULL CHECK (transaction_type IN ('income', 'expense', 'salary', 'tax', 'deduction')),
    category VARCHAR(100) NOT NULL,
    subcategory VARCHAR(100),
    amount DECIMAL(15,2) NOT NULL,
    description TEXT,
    reference_number VARCHAR(100),
    transaction_date DATE NOT NULL,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- 7. TAX FILINGS TABLE (Enhanced from original)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.tax_filings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    filing_type VARCHAR(50) NOT NULL CHECK (filing_type IN ('ITR-1', 'ITR-2', 'ITR-3', 'ITR-4', 'GST', 'TDS')),
    financial_year VARCHAR(10) NOT NULL, -- e.g., '2024-25'
    quarter VARCHAR(10), -- For GST filings
    status VARCHAR(50) DEFAULT 'draft' CHECK (status IN ('draft', 'pending', 'submitted', 'approved', 'rejected')),
    filing_data JSONB, -- Complete filing information
    acknowledgment_number VARCHAR(100),
    submitted_at TIMESTAMP WITH TIME ZONE,
    due_date DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- 8. TAX FILING METADATA TABLE (Enhanced from original)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.tax_filing_metadata (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tax_filing_id UUID NOT NULL REFERENCES public.tax_filings(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    document_type VARCHAR(100), -- 'form16', 'salary_certificate', etc.
    file_name VARCHAR(255),
    file_size INTEGER,
    mime_type VARCHAR(100),
    url TEXT NOT NULL,
    uploaded_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- 9. COMPLIANCE REMINDERS TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS public.compliance_reminders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    reminder_type VARCHAR(100) NOT NULL, -- 'tax_filing', 'payroll_due', 'compliance_check'
    title VARCHAR(255) NOT NULL,
    description TEXT,
    due_date DATE NOT NULL,
    priority VARCHAR(20) DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'critical')),
    status VARCHAR(50) DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'dismissed')),
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- 10. AUDIT LOGS TABLE
-- =====================================================
CREATE TABLE IF NOT EXISTS public.audit_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    business_id UUID REFERENCES public.businesses(id) ON DELETE CASCADE,
    user_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(100), -- 'payroll', 'employee', 'tax_filing'
    entity_id UUID,
    old_values JSONB,
    new_values JSONB,
    ip_address INET,
    user_agent TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- INDEXES FOR PERFORMANCE
-- =====================================================

-- Users indexes
CREATE INDEX IF NOT EXISTS idx_users_email ON public.users(email);
CREATE INDEX IF NOT EXISTS idx_users_role ON public.users(role);

-- Businesses indexes
CREATE INDEX IF NOT EXISTS idx_businesses_owner_id ON public.businesses(owner_id);
CREATE INDEX IF NOT EXISTS idx_businesses_active ON public.businesses(is_active);

-- Employees indexes
CREATE INDEX IF NOT EXISTS idx_employees_business_id ON public.employees(business_id);
CREATE INDEX IF NOT EXISTS idx_employees_user_id ON public.employees(user_id);
CREATE INDEX IF NOT EXISTS idx_employees_active ON public.employees(is_active);

-- Payroll runs indexes
CREATE INDEX IF NOT EXISTS idx_payroll_runs_business_id ON public.payroll_runs(business_id);
CREATE INDEX IF NOT EXISTS idx_payroll_runs_status ON public.payroll_runs(status);
CREATE INDEX IF NOT EXISTS idx_payroll_runs_pay_date ON public.payroll_runs(pay_date);

-- Payslips indexes
CREATE INDEX IF NOT EXISTS idx_payslips_payroll_run_id ON public.payslips(payroll_run_id);
CREATE INDEX IF NOT EXISTS idx_payslips_employee_id ON public.payslips(employee_id);

-- Transactions indexes
CREATE INDEX IF NOT EXISTS idx_transactions_business_id ON public.transactions(business_id);
CREATE INDEX IF NOT EXISTS idx_transactions_type ON public.transactions(transaction_type);
CREATE INDEX IF NOT EXISTS idx_transactions_date ON public.transactions(transaction_date);
CREATE INDEX IF NOT EXISTS idx_transactions_category ON public.transactions(category);

-- Tax filings indexes
CREATE INDEX IF NOT EXISTS idx_tax_filings_business_id ON public.tax_filings(business_id);
CREATE INDEX IF NOT EXISTS idx_tax_filings_user_id ON public.tax_filings(user_id);
CREATE INDEX IF NOT EXISTS idx_tax_filings_type ON public.tax_filings(filing_type);
CREATE INDEX IF NOT EXISTS idx_tax_filings_status ON public.tax_filings(status);
CREATE INDEX IF NOT EXISTS idx_tax_filings_year ON public.tax_filings(financial_year);

-- Compliance reminders indexes
CREATE INDEX IF NOT EXISTS idx_compliance_reminders_business_id ON public.compliance_reminders(business_id);
CREATE INDEX IF NOT EXISTS idx_compliance_reminders_due_date ON public.compliance_reminders(due_date);
CREATE INDEX IF NOT EXISTS idx_compliance_reminders_status ON public.compliance_reminders(status);

-- Audit logs indexes
CREATE INDEX IF NOT EXISTS idx_audit_logs_business_id ON public.audit_logs(business_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_user_id ON public.audit_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON public.audit_logs(created_at);

-- =====================================================
-- NO ROW LEVEL SECURITY - DEMO PROJECT
-- =====================================================
-- RLS is disabled for demo purposes - all data is accessible
-- This makes development and testing much easier

-- Explicitly disable RLS on all tables (in case it was enabled)
ALTER TABLE public.users DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.businesses DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.employees DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.payroll_runs DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.payslips DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.tax_filings DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.tax_filing_metadata DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.compliance_reminders DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs DISABLE ROW LEVEL SECURITY;

-- =====================================================
-- FUNCTIONS AND TRIGGERS
-- =====================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Add updated_at triggers to all relevant tables
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON public.users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_businesses_updated_at BEFORE UPDATE ON public.businesses
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_employees_updated_at BEFORE UPDATE ON public.employees
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_payroll_runs_updated_at BEFORE UPDATE ON public.payroll_runs
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_payslips_updated_at BEFORE UPDATE ON public.payslips
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_transactions_updated_at BEFORE UPDATE ON public.transactions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_tax_filings_updated_at BEFORE UPDATE ON public.tax_filings
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_compliance_reminders_updated_at BEFORE UPDATE ON public.compliance_reminders
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- SAMPLE DATA FOR DEMO
-- =====================================================

-- Insert sample users
INSERT INTO public.users (id, email, full_name, role, is_active, email_verified) VALUES 
('550e8400-e29b-41d4-a716-446655440000', 'admin@augmentpayroll.com', 'System Admin', 'admin', true, true),
('550e8400-e29b-41d4-a716-446655440001', 'john.doe@company.com', 'John Doe', 'user', true, true),
('550e8400-e29b-41d4-a716-446655440002', 'jane.smith@company.com', 'Jane Smith', 'hr', true, true),
('550e8400-e29b-41d4-a716-446655440003', 'mike.wilson@company.com', 'Mike Wilson', 'accountant', true, true)
ON CONFLICT (id) DO NOTHING;

-- Insert sample businesses
INSERT INTO public.businesses (id, name, owner_id, business_type, registration_number, tax_id) VALUES 
('660e8400-e29b-41d4-a716-446655440000', 'Tech Solutions Pvt Ltd', '550e8400-e29b-41d4-a716-446655440001', 'company', 'CIN123456789', 'GSTIN123456789'),
('660e8400-e29b-41d4-a716-446655440001', 'Digital Marketing Agency', '550e8400-e29b-41d4-a716-446655440002', 'company', 'CIN987654321', 'GSTIN987654321')
ON CONFLICT (id) DO NOTHING;

-- Insert sample employees
INSERT INTO public.employees (id, business_id, employee_id, full_name, email, designation, department, hire_date, salary_structure) VALUES 
('770e8400-e29b-41d4-a716-446655440000', '660e8400-e29b-41d4-a716-446655440000', 'EMP001', 'Alice Johnson', 'alice@techsolutions.com', 'Software Developer', 'Engineering', '2024-01-15', '{"basic_salary": 50000, "hra": 20000, "da": 5000}'),
('770e8400-e29b-41d4-a716-446655440001', '660e8400-e29b-41d4-a716-446655440000', 'EMP002', 'Bob Brown', 'bob@techsolutions.com', 'Senior Developer', 'Engineering', '2023-06-01', '{"basic_salary": 70000, "hra": 28000, "da": 7000}'),
('770e8400-e29b-41d4-a716-446655440002', '660e8400-e29b-41d4-a716-446655440000', 'EMP003', 'Carol Davis', 'carol@techsolutions.com', 'HR Manager', 'Human Resources', '2023-03-10', '{"basic_salary": 60000, "hra": 24000, "da": 6000}')
ON CONFLICT (id) DO NOTHING;

-- Insert sample payroll run
INSERT INTO public.payroll_runs (id, business_id, run_name, pay_period_start, pay_period_end, pay_date, status, total_gross_amount, total_deductions, total_net_amount) VALUES 
('880e8400-e29b-41d4-a716-446655440000', '660e8400-e29b-41d4-a716-446655440000', 'January 2025 Payroll', '2025-01-01', '2025-01-31', '2025-02-01', 'completed', 255000.00, 38250.00, 216750.00)
ON CONFLICT (id) DO NOTHING;

-- Insert sample payslips
INSERT INTO public.payslips (id, payroll_run_id, employee_id, gross_salary, basic_salary, allowances, deductions, net_salary, tax_deductions) VALUES 
('990e8400-e29b-41d4-a716-446655440000', '880e8400-e29b-41d4-a716-446655440000', '770e8400-e29b-41d4-a716-446655440000', 75000.00, 50000.00, '{"hra": 20000, "da": 5000}', '{"pf": 6000, "esi": 562.50, "tds": 5000}', 63437.50, 5000.00),
('990e8400-e29b-41d4-a716-446655440001', '880e8400-e29b-41d4-a716-446655440000', '770e8400-e29b-41d4-a716-446655440001', 105000.00, 70000.00, '{"hra": 28000, "da": 7000}', '{"pf": 8400, "esi": 787.50, "tds": 8000}', 87812.50, 8000.00),
('990e8400-e29b-41d4-a716-446655440002', '880e8400-e29b-41d4-a716-446655440000', '770e8400-e29b-41d4-a716-446655440002', 90000.00, 60000.00, '{"hra": 24000, "da": 6000}', '{"pf": 7200, "esi": 675, "tds": 6500}', 75625.00, 6500.00)
ON CONFLICT (id) DO NOTHING;

-- Insert sample transactions
INSERT INTO public.transactions (id, business_id, transaction_type, category, amount, description, transaction_date) VALUES 
('aa0e8400-e29b-41d4-a716-446655440000', '660e8400-e29b-41d4-a716-446655440000', 'expense', 'Salary', 216750.00, 'January 2025 Salary Payment', '2025-02-01'),
('aa0e8400-e29b-41d4-a716-446655440001', '660e8400-e29b-41d4-a716-446655440000', 'income', 'Project Revenue', 500000.00, 'Q1 Project Completion Payment', '2025-01-15'),
('aa0e8400-e29b-41d4-a716-446655440002', '660e8400-e29b-41d4-a716-446655440000', 'expense', 'Office Rent', 25000.00, 'January Office Rent', '2025-01-01'),
('aa0e8400-e29b-41d4-a716-446655440003', '660e8400-e29b-41d4-a716-446655440000', 'expense', 'Utilities', 5000.00, 'Electricity and Internet Bills', '2025-01-05')
ON CONFLICT (id) DO NOTHING;

-- Insert sample tax filings
INSERT INTO public.tax_filings (id, business_id, user_id, filing_type, financial_year, status, due_date) VALUES 
('bb0e8400-e29b-41d4-a716-446655440000', '660e8400-e29b-41d4-a716-446655440000', '550e8400-e29b-41d4-a716-446655440001', 'ITR-1', '2024-25', 'pending', '2025-07-31'),
('bb0e8400-e29b-41d4-a716-446655440001', '660e8400-e29b-41d4-a716-446655440000', '550e8400-e29b-41d4-a716-446655440001', 'GST', '2024-25', 'submitted', '2025-01-20'),
('bb0e8400-e29b-41d4-a716-446655440002', '660e8400-e29b-41d4-a716-446655440000', '550e8400-e29b-41d4-a716-446655440001', 'ITR-4', '2024-25', 'draft', '2025-07-31')
ON CONFLICT (id) DO NOTHING;

-- Insert sample compliance reminders
INSERT INTO public.compliance_reminders (id, business_id, reminder_type, title, description, due_date, priority) VALUES 
('cc0e8400-e29b-41d4-a716-446655440000', '660e8400-e29b-41d4-a716-446655440000', 'tax_filing', 'GST Return Filing Due', 'Monthly GST return filing for January 2025', '2025-02-20', 'high'),
('cc0e8400-e29b-41d4-a716-446655440001', '660e8400-e29b-41d4-a716-446655440000', 'payroll_due', 'February Payroll Processing', 'Process February 2025 payroll by month end', '2025-02-28', 'medium'),
('cc0e8400-e29b-41d4-a716-446655440002', '660e8400-e29b-41d4-a716-446655440000', 'compliance_check', 'PF Compliance Review', 'Review PF compliance for Q4 2024', '2025-02-15', 'low')
ON CONFLICT (id) DO NOTHING;

-- =====================================================
-- COMPLETION MESSAGE
-- =====================================================

-- Add a comment to confirm schema creation
COMMENT ON SCHEMA public IS 'Augment Payroll Database Schema - Created successfully';

-- Log the completion
DO $$
BEGIN
    RAISE NOTICE '🎉 Augment Payroll database schema has been created successfully!';
    RAISE NOTICE '📊 Tables created: users, businesses, employees, payroll_runs, payslips, transactions, tax_filings, tax_filing_metadata, compliance_reminders, audit_logs';
    RAISE NOTICE '⚡ Indexes and triggers have been applied for optimal performance';
    RAISE NOTICE '🔓 RLS is DISABLED - All data is accessible for demo purposes';
    RAISE NOTICE '📝 Sample data has been inserted for immediate testing';
    RAISE NOTICE '✅ Ready to use! You can now start the application and test all features.';
END $$;
