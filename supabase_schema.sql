-- ============================================================================
-- SMARTFINANCE AI - SUPABASE (POSTGRESQL) DATABASE SCHEMA & RLS POLICIES
-- Chạy toàn bộ file này trong Supabase Dashboard -> SQL Editor -> New query -> Run
-- ============================================================================

-- 1. Bảng profiles (liên kết 1-1 với auth.users của Supabase Auth)
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Bảng categories (user_id IS NULL là danh mục mặc định của hệ thống)
CREATE TABLE IF NOT EXISTS public.categories (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
  icon TEXT NOT NULL,
  color TEXT NOT NULL
);

-- 3. Bảng transactions (lưu số tiền VNĐ bằng BIGINT tránh sai số số thực)
CREATE TABLE IF NOT EXISTS public.transactions (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  category_id BIGINT NOT NULL REFERENCES public.categories(id) ON DELETE RESTRICT,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  note TEXT,
  transaction_date TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Bảng budgets (ngân sách theo tháng & danh mục)
CREATE TABLE IF NOT EXISTS public.budgets (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  category_id BIGINT NOT NULL REFERENCES public.categories(id) ON DELETE CASCADE,
  amount BIGINT NOT NULL CHECK (amount > 0),
  month SMALLINT NOT NULL CHECK (month BETWEEN 1 AND 12),
  year SMALLINT NOT NULL CHECK (year >= 2000),
  UNIQUE (user_id, category_id, month, year)
);

-- 5. Bảng savings_goals (mục tiêu tiết kiệm)
CREATE TABLE IF NOT EXISTS public.savings_goals (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  target_amount BIGINT NOT NULL CHECK (target_amount > 0),
  saved_amount BIGINT NOT NULL DEFAULT 0 CHECK (saved_amount >= 0),
  start_date DATE NOT NULL,
  deadline DATE NOT NULL,
  status TEXT NOT NULL DEFAULT 'in_progress' CHECK (status IN ('in_progress', 'completed'))
);

-- 6. Bảng savings_contributions (lịch sử đóng góp cho từng mục tiêu)
CREATE TABLE IF NOT EXISTS public.savings_contributions (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  goal_id BIGINT NOT NULL REFERENCES public.savings_goals(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  amount BIGINT NOT NULL CHECK (amount > 0),
  contribution_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  note TEXT
);

-- ============================================================================
-- INDEXES TỐI ƯU TRUY VẤN & RLS
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_categories_user_type ON public.categories (user_id, type);
CREATE INDEX IF NOT EXISTS idx_transactions_user_date ON public.transactions (user_id, transaction_date DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_user_cat ON public.transactions (user_id, category_id);
CREATE INDEX IF NOT EXISTS idx_budgets_user_my ON public.budgets (user_id, year, month);
CREATE INDEX IF NOT EXISTS idx_savings_goals_user ON public.savings_goals (user_id);
CREATE INDEX IF NOT EXISTS idx_contributions_goal ON public.savings_contributions (goal_id);
CREATE INDEX IF NOT EXISTS idx_contributions_user ON public.savings_contributions (user_id);

-- ============================================================================
-- TRIGGER TỰ ĐỘNG TẠO PROFILE KHI USER ĐĂNG KÝ QUA SUPABASE AUTH
-- ============================================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, email)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data ->> 'full_name', split_part(NEW.email, '@', 1)),
    NEW.email
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================================================
-- TRIGGER TỰ ĐỘNG CẬP NHẬT saved_amount & status CỦA savings_goals
-- ============================================================================
CREATE OR REPLACE FUNCTION public.sync_savings_goal_totals()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_goal_id BIGINT;
  v_total BIGINT;
  v_target BIGINT;
BEGIN
  v_goal_id := COALESCE(NEW.goal_id, OLD.goal_id);

  SELECT COALESCE(SUM(amount), 0) INTO v_total
  FROM public.savings_contributions
  WHERE goal_id = v_goal_id;

  SELECT target_amount INTO v_target
  FROM public.savings_goals
  WHERE id = v_goal_id;

  IF v_target IS NOT NULL THEN
    UPDATE public.savings_goals
    SET
      saved_amount = v_total,
      status = CASE WHEN v_total >= v_target THEN 'completed' ELSE 'in_progress' END
    WHERE id = v_goal_id;
  END IF;

  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS on_savings_contribution_changed ON public.savings_contributions;
CREATE TRIGGER on_savings_contribution_changed
  AFTER INSERT OR UPDATE OR DELETE ON public.savings_contributions
  FOR EACH ROW EXECUTE FUNCTION public.sync_savings_goal_totals();

-- ============================================================================
-- CẤP QUYỀN DATA API (BẮT BUỘC NẾU CHƯA BẬT AUTO-GRANT)
-- ============================================================================
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.profiles,
  public.categories,
  public.transactions,
  public.budgets,
  public.savings_goals,
  public.savings_contributions
TO authenticated;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated;

-- ============================================================================
-- BẬT ROW LEVEL SECURITY (RLS) & POLICIES BẢO VỆ DỮ LIỆU TỪNG NGƯỜI DÙNG
-- ============================================================================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.savings_goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.savings_contributions ENABLE ROW LEVEL SECURITY;

-- Profiles
DROP POLICY IF EXISTS "profiles_select_own" ON public.profiles;
CREATE POLICY "profiles_select_own" ON public.profiles
  FOR SELECT TO authenticated USING ((SELECT auth.uid()) = id);

DROP POLICY IF EXISTS "profiles_insert_own" ON public.profiles;
CREATE POLICY "profiles_insert_own" ON public.profiles
  FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) = id);

DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;
CREATE POLICY "profiles_update_own" ON public.profiles
  FOR UPDATE TO authenticated
  USING ((SELECT auth.uid()) = id)
  WITH CHECK ((SELECT auth.uid()) = id);

-- Categories (đọc được danh mục mặc định user_id IS NULL hoặc của chính mình)
DROP POLICY IF EXISTS "categories_select_default_or_own" ON public.categories;
CREATE POLICY "categories_select_default_or_own" ON public.categories
  FOR SELECT TO authenticated USING (user_id IS NULL OR (SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "categories_insert_own" ON public.categories;
CREATE POLICY "categories_insert_own" ON public.categories
  FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "categories_update_own" ON public.categories;
CREATE POLICY "categories_update_own" ON public.categories
  FOR UPDATE TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "categories_delete_own" ON public.categories;
CREATE POLICY "categories_delete_own" ON public.categories
  FOR DELETE TO authenticated USING ((SELECT auth.uid()) = user_id);

-- Transactions
DROP POLICY IF EXISTS "transactions_select_own" ON public.transactions;
CREATE POLICY "transactions_select_own" ON public.transactions
  FOR SELECT TO authenticated USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "transactions_insert_own" ON public.transactions;
CREATE POLICY "transactions_insert_own" ON public.transactions
  FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "transactions_update_own" ON public.transactions;
CREATE POLICY "transactions_update_own" ON public.transactions
  FOR UPDATE TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "transactions_delete_own" ON public.transactions;
CREATE POLICY "transactions_delete_own" ON public.transactions
  FOR DELETE TO authenticated USING ((SELECT auth.uid()) = user_id);

-- Budgets
DROP POLICY IF EXISTS "budgets_select_own" ON public.budgets;
CREATE POLICY "budgets_select_own" ON public.budgets
  FOR SELECT TO authenticated USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "budgets_insert_own" ON public.budgets;
CREATE POLICY "budgets_insert_own" ON public.budgets
  FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "budgets_update_own" ON public.budgets;
CREATE POLICY "budgets_update_own" ON public.budgets
  FOR UPDATE TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "budgets_delete_own" ON public.budgets;
CREATE POLICY "budgets_delete_own" ON public.budgets
  FOR DELETE TO authenticated USING ((SELECT auth.uid()) = user_id);

-- Savings Goals
DROP POLICY IF EXISTS "savings_goals_select_own" ON public.savings_goals;
CREATE POLICY "savings_goals_select_own" ON public.savings_goals
  FOR SELECT TO authenticated USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "savings_goals_insert_own" ON public.savings_goals;
CREATE POLICY "savings_goals_insert_own" ON public.savings_goals
  FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "savings_goals_update_own" ON public.savings_goals;
CREATE POLICY "savings_goals_update_own" ON public.savings_goals
  FOR UPDATE TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "savings_goals_delete_own" ON public.savings_goals;
CREATE POLICY "savings_goals_delete_own" ON public.savings_goals
  FOR DELETE TO authenticated USING ((SELECT auth.uid()) = user_id);

-- Savings Contributions
DROP POLICY IF EXISTS "savings_contributions_select_own" ON public.savings_contributions;
CREATE POLICY "savings_contributions_select_own" ON public.savings_contributions
  FOR SELECT TO authenticated USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "savings_contributions_insert_own" ON public.savings_contributions;
CREATE POLICY "savings_contributions_insert_own" ON public.savings_contributions
  FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "savings_contributions_update_own" ON public.savings_contributions;
CREATE POLICY "savings_contributions_update_own" ON public.savings_contributions
  FOR UPDATE TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "savings_contributions_delete_own" ON public.savings_contributions;
CREATE POLICY "savings_contributions_delete_own" ON public.savings_contributions
  FOR DELETE TO authenticated USING ((SELECT auth.uid()) = user_id);

-- ============================================================================
-- SEED 14 DANH MỤC MẶC ĐỊNH CỦA HỆ THỐNG (CHỈ CHÈN NẾU CHƯA CÓ)
-- ============================================================================
INSERT INTO public.categories (user_id, name, type, icon, color)
SELECT NULL, v.name, v.type, v.icon, v.color
FROM (VALUES
  -- 5 danh mục thu nhập
  ('Lương', 'income', 'account_balance_wallet', '#00B894'),
  ('Thưởng', 'income', 'card_giftcard', '#0984E3'),
  ('Kinh doanh', 'income', 'store', '#6C5CE7'),
  ('Tiền được cho', 'income', 'volunteer_activism', '#E84393'),
  ('Thu nhập khác', 'income', 'savings', '#00CEC9'),
  -- 9 danh mục chi tiêu
  ('Ăn uống', 'expense', 'restaurant', '#FF7675'),
  ('Mua sắm', 'expense', 'shopping_bag', '#FD79A8'),
  ('Di chuyển', 'expense', 'directions_car', '#74B9FF'),
  ('Nhà ở', 'expense', 'home', '#E17055'),
  ('Học tập', 'expense', 'school', '#6C5CE7'),
  ('Giải trí', 'expense', 'sports_esports', '#A29BFE'),
  ('Y tế', 'expense', 'medical_services', '#00B894'),
  ('Hóa đơn', 'expense', 'receipt_long', '#FDCB6E'),
  ('Chi tiêu khác', 'expense', 'more_horiz', '#B2BEC3')
) AS v(name, type, icon, color)
WHERE NOT EXISTS (
  SELECT 1 FROM public.categories c
  WHERE c.user_id IS NULL AND c.name = v.name AND c.type = v.type
);
