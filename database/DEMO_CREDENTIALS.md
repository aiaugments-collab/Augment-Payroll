# Demo Login Credentials

After applying the complete schema, you can use these credentials to test the application:

## Test Users

All users have the password: **`password123`**

### 1. Admin User
- **Email**: `admin@augmentpayroll.com`
- **Password**: `password123`
- **Role**: Admin (is_admin: true)
- **Name**: System Admin

### 2. Regular User
- **Email**: `john.doe@company.com`
- **Password**: `password123`
- **Role**: User (is_admin: false)
- **Name**: John Doe

### 3. HR User
- **Email**: `jane.smith@company.com`
- **Password**: `password123`
- **Role**: User (is_admin: false)
- **Name**: Jane Smith

### 4. Accountant User
- **Email**: `mike.wilson@company.com`
- **Password**: `password123`
- **Role**: User (is_admin: false)
- **Name**: Mike Wilson

## Sample Business Data

The schema includes:
- **2 Sample Businesses** (Tech Solutions Pvt Ltd, Digital Marketing Agency)
- **3 Sample Employees** with salary structures
- **1 Completed Payroll Run** for January 2025
- **3 Payslips** with realistic deductions
- **Multiple Transactions** (salary payments, income, expenses)
- **Tax Filings** (ITR-1, ITR-4, GST)
- **Compliance Reminders** for upcoming deadlines

## Quick Test Flow

1. **Login** with any of the above credentials
2. **View Dashboard** - See sample transactions and statistics
3. **Check Payroll** - View completed payroll runs and payslips
4. **Tax Filing** - See pending and submitted tax returns
5. **Add Business** - Create new business entities
6. **Employee Management** - Add/edit employee records

## Database Structure

The schema matches the existing codebase expectations:
- ✅ `users.name` (not full_name)
- ✅ `users.is_admin` (boolean, not role)
- ✅ `users.profile_pic` (not profile_image_url)
- ✅ `users.password` (bcrypt hashed)
- ✅ No RLS policies (all data accessible)
- ✅ Sample data for immediate testing

## Ready to Demo! 🎉

Your Augment Payroll system is now fully functional with realistic sample data.
