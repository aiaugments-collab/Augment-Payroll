-- =====================================================
-- Augment Payroll - Schema Update Script
-- =====================================================
-- This script updates the existing schema to match the codebase requirements
-- Apply this in Supabase Dashboard > SQL Editor after the complete schema
-- =====================================================

-- Add missing columns to users table
ALTER TABLE public.users 
ADD COLUMN IF NOT EXISTS name VARCHAR(255),
ADD COLUMN IF NOT EXISTS is_admin BOOLEAN DEFAULT false,
ADD COLUMN IF NOT EXISTS profile_pic TEXT,
ADD COLUMN IF NOT EXISTS password VARCHAR(255);

-- Handle password column variations
DO $$
BEGIN
    -- If both password_hash and password exist, copy data and drop password_hash
    IF EXISTS (SELECT 1 FROM information_schema.columns 
               WHERE table_name = 'users' AND column_name = 'password_hash') 
       AND EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'users' AND column_name = 'password') THEN
        -- Copy data from password_hash to password if password is empty
        UPDATE public.users SET password = password_hash WHERE password IS NULL;
        -- Drop the duplicate column
        ALTER TABLE public.users DROP COLUMN password_hash;
    
    -- If only password_hash exists, rename it to password
    ELSIF EXISTS (SELECT 1 FROM information_schema.columns 
                  WHERE table_name = 'users' AND column_name = 'password_hash') THEN
        ALTER TABLE public.users RENAME COLUMN password_hash TO password;
    END IF;
    
    -- Ensure password column has correct type
    IF EXISTS (SELECT 1 FROM information_schema.columns 
               WHERE table_name = 'users' AND column_name = 'password') THEN
        ALTER TABLE public.users ALTER COLUMN password TYPE VARCHAR(255);
    END IF;
END $$;

-- Rename full_name to name if it exists
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.columns 
               WHERE table_name = 'users' AND column_name = 'full_name') THEN
        -- Copy data from full_name to name
        UPDATE public.users SET name = full_name WHERE name IS NULL;
        -- Drop the old column
        ALTER TABLE public.users DROP COLUMN full_name;
    END IF;
END $$;

-- Rename profile_image_url to profile_pic if it exists
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.columns 
               WHERE table_name = 'users' AND column_name = 'profile_image_url') THEN
        -- Copy data from profile_image_url to profile_pic
        UPDATE public.users SET profile_pic = profile_image_url WHERE profile_pic IS NULL;
        -- Drop the old column
        ALTER TABLE public.users DROP COLUMN profile_image_url;
    END IF;
END $$;

-- Convert role column to is_admin if it exists
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.columns 
               WHERE table_name = 'users' AND column_name = 'role') THEN
        -- Set is_admin based on role
        UPDATE public.users SET is_admin = (role = 'admin') WHERE is_admin IS NULL;
        -- Drop the old column
        ALTER TABLE public.users DROP COLUMN role;
    END IF;
END $$;

-- Update employees table - rename full_name to name if it exists
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.columns 
               WHERE table_name = 'employees' AND column_name = 'full_name') THEN
        -- Add name column if it doesn't exist
        ALTER TABLE public.employees ADD COLUMN IF NOT EXISTS name VARCHAR(255);
        -- Copy data from full_name to name
        UPDATE public.employees SET name = full_name WHERE name IS NULL;
        -- Drop the old column
        ALTER TABLE public.employees DROP COLUMN full_name;
    END IF;
END $$;

-- Clear existing sample data and insert new compatible data
DELETE FROM public.tax_filing_metadata;
DELETE FROM public.compliance_reminders;
DELETE FROM public.tax_filings;
DELETE FROM public.transactions;
DELETE FROM public.payslips;
DELETE FROM public.payroll_runs;
DELETE FROM public.employees;
DELETE FROM public.businesses;
DELETE FROM public.users;

-- Insert sample users with correct structure (password is bcrypt hash of 'password123')
INSERT INTO public.users (id, email, name, password, is_admin, is_active, email_verified) VALUES 
('550e8400-e29b-41d4-a716-446655440000', 'admin@augmentpayroll.com', 'System Admin', '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', true, true, true),
('550e8400-e29b-41d4-a716-446655440001', 'john.doe@company.com', 'John Doe', '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', false, true, true),
('550e8400-e29b-41d4-a716-446655440002', 'jane.smith@company.com', 'Jane Smith', '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', false, true, true),
('550e8400-e29b-41d4-a716-446655440003', 'mike.wilson@company.com', 'Mike Wilson', '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', false, true, true);

-- Insert sample businesses
INSERT INTO public.businesses (id, name, owner_id, business_type, registration_number, tax_id) VALUES 
('660e8400-e29b-41d4-a716-446655440000', 'Tech Solutions Pvt Ltd', '550e8400-e29b-41d4-a716-446655440001', 'company', 'CIN123456789', 'GSTIN123456789'),
('660e8400-e29b-41d4-a716-446655440001', 'Digital Marketing Agency', '550e8400-e29b-41d4-a716-446655440002', 'company', 'CIN987654321', 'GSTIN987654321');

-- Insert sample employees
INSERT INTO public.employees (id, business_id, employee_id, name, email, designation, department, hire_date, salary_structure) VALUES 
('770e8400-e29b-41d4-a716-446655440000', '660e8400-e29b-41d4-a716-446655440000', 'EMP001', 'Alice Johnson', 'alice@techsolutions.com', 'Software Developer', 'Engineering', '2024-01-15', '{"basic_salary": 50000, "hra": 20000, "da": 5000}'),
('770e8400-e29b-41d4-a716-446655440001', '660e8400-e29b-41d4-a716-446655440000', 'EMP002', 'Bob Brown', 'bob@techsolutions.com', 'Senior Developer', 'Engineering', '2023-06-01', '{"basic_salary": 70000, "hra": 28000, "da": 7000}'),
('770e8400-e29b-41d4-a716-446655440002', '660e8400-e29b-41d4-a716-446655440000', 'EMP003', 'Carol Davis', 'carol@techsolutions.com', 'HR Manager', 'Human Resources', '2023-03-10', '{"basic_salary": 60000, "hra": 24000, "da": 6000}');

-- Insert sample payroll run
INSERT INTO public.payroll_runs (id, business_id, run_name, pay_period_start, pay_period_end, pay_date, status, total_gross_amount, total_deductions, total_net_amount) VALUES 
('880e8400-e29b-41d4-a716-446655440000', '660e8400-e29b-41d4-a716-446655440000', 'January 2025 Payroll', '2025-01-01', '2025-01-31', '2025-02-01', 'completed', 255000.00, 38250.00, 216750.00);

-- Insert sample payslips
INSERT INTO public.payslips (id, payroll_run_id, employee_id, gross_salary, basic_salary, allowances, deductions, net_salary, tax_deductions) VALUES 
('990e8400-e29b-41d4-a716-446655440000', '880e8400-e29b-41d4-a716-446655440000', '770e8400-e29b-41d4-a716-446655440000', 75000.00, 50000.00, '{"hra": 20000, "da": 5000}', '{"pf": 6000, "esi": 562.50, "tds": 5000}', 63437.50, 5000.00),
('990e8400-e29b-41d4-a716-446655440001', '880e8400-e29b-41d4-a716-446655440000', '770e8400-e29b-41d4-a716-446655440001', 105000.00, 70000.00, '{"hra": 28000, "da": 7000}', '{"pf": 8400, "esi": 787.50, "tds": 8000}', 87812.50, 8000.00),
('990e8400-e29b-41d4-a716-446655440002', '880e8400-e29b-41d4-a716-446655440000', '770e8400-e29b-41d4-a716-446655440002', 90000.00, 60000.00, '{"hra": 24000, "da": 6000}', '{"pf": 7200, "esi": 675, "tds": 6500}', 75625.00, 6500.00);

-- Insert sample transactions
INSERT INTO public.transactions (id, business_id, transaction_type, category, amount, description, transaction_date) VALUES 
('aa0e8400-e29b-41d4-a716-446655440000', '660e8400-e29b-41d4-a716-446655440000', 'expense', 'Salary', 216750.00, 'January 2025 Salary Payment', '2025-02-01'),
('aa0e8400-e29b-41d4-a716-446655440001', '660e8400-e29b-41d4-a716-446655440000', 'income', 'Project Revenue', 500000.00, 'Q1 Project Completion Payment', '2025-01-15'),
('aa0e8400-e29b-41d4-a716-446655440002', '660e8400-e29b-41d4-a716-446655440000', 'expense', 'Office Rent', 25000.00, 'January Office Rent', '2025-01-01'),
('aa0e8400-e29b-41d4-a716-446655440003', '660e8400-e29b-41d4-a716-446655440000', 'expense', 'Utilities', 5000.00, 'Electricity and Internet Bills', '2025-01-05');

-- Insert sample tax filings
INSERT INTO public.tax_filings (id, business_id, user_id, filing_type, financial_year, status, due_date) VALUES 
('bb0e8400-e29b-41d4-a716-446655440000', '660e8400-e29b-41d4-a716-446655440000', '550e8400-e29b-41d4-a716-446655440001', 'ITR-1', '2024-25', 'pending', '2025-07-31'),
('bb0e8400-e29b-41d4-a716-446655440001', '660e8400-e29b-41d4-a716-446655440000', '550e8400-e29b-41d4-a716-446655440001', 'GST', '2024-25', 'submitted', '2025-01-20'),
('bb0e8400-e29b-41d4-a716-446655440002', '660e8400-e29b-41d4-a716-446655440000', '550e8400-e29b-41d4-a716-446655440001', 'ITR-4', '2024-25', 'draft', '2025-07-31');

-- Insert sample compliance reminders
INSERT INTO public.compliance_reminders (id, business_id, reminder_type, title, description, due_date, priority) VALUES 
('cc0e8400-e29b-41d4-a716-446655440000', '660e8400-e29b-41d4-a716-446655440000', 'tax_filing', 'GST Return Filing Due', 'Monthly GST return filing for January 2025', '2025-02-20', 'high'),
('cc0e8400-e29b-41d4-a716-446655440001', '660e8400-e29b-41d4-a716-446655440000', 'payroll_due', 'February Payroll Processing', 'Process February 2025 payroll by month end', '2025-02-28', 'medium'),
('cc0e8400-e29b-41d4-a716-446655440002', '660e8400-e29b-41d4-a716-446655440000', 'compliance_check', 'PF Compliance Review', 'Review PF compliance for Q4 2024', '2025-02-15', 'low');

-- Success message
DO $$
BEGIN
    RAISE NOTICE '🔧 Schema updated successfully!';
    RAISE NOTICE '✅ Users table now has: name, is_admin, profile_pic columns';
    RAISE NOTICE '✅ Employees table now uses name (not full_name)';
    RAISE NOTICE '✅ Sample data refreshed with correct structure';
    RAISE NOTICE '🎯 Ready to test! Login with: admin@augmentpayroll.com / password123';
END $$;
