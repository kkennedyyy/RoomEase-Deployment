
-- ============================================================
-- Migration 3: Household Security
-- Restricts access to authorized household members.
-- ============================================================

BEGIN;

-- Remove default client permissions before granting
-- only the operations required by the PoC.

REVOKE ALL ON TABLE
    public.profiles,
    public.households,
    public.household_members,
    public.chores,
    public.expenses,
    public.expense_splits,
    public.inventory_items,
    public.announcements,
    public.calendar_events
FROM PUBLIC, anon, authenticated;


-- MEMBERSHIP HELPER FUNCTIONS
-- Determines whether the current user belongs to a household.
-- SECURITY DEFINER avoids recursive membership RLS policies.

CREATE OR REPLACE FUNCTION public.is_household_member(
    p_household_id UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.household_members
        WHERE household_id = p_household_id
        AND user_id = auth.uid()
    );
$$;


-- Determines whether the current user owns a household.

CREATE OR REPLACE FUNCTION public.is_household_owner(
    p_household_id UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.household_members
        WHERE household_id = p_household_id
        AND user_id = auth.uid()
        AND role = 'owner'
    );
$$;


-- Determines whether two users share a household.

CREATE OR REPLACE FUNCTION public.shares_household(
    p_user_id UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.household_members AS current_member
        JOIN public.household_members AS other_member
            ON current_member.household_id =
               other_member.household_id
        WHERE current_member.user_id = auth.uid()
        AND other_member.user_id = p_user_id
    );
$$;


-- Restrict helper function execution.

REVOKE ALL ON FUNCTION public.is_household_member(UUID)
FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION public.is_household_owner(UUID)
FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION public.shares_household(UUID)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.is_household_member(UUID)
TO authenticated;

GRANT EXECUTE ON FUNCTION public.is_household_owner(UUID)
TO authenticated;

GRANT EXECUTE ON FUNCTION public.shares_household(UUID)
TO authenticated;


-- 1. PROFILES

GRANT SELECT ON public.profiles TO authenticated;

GRANT UPDATE (full_name, avatar_url)
ON public.profiles TO authenticated;


CREATE POLICY "Users can view their profile and roommates"
ON public.profiles
FOR SELECT
TO authenticated
USING (
    id = auth.uid()
    OR public.shares_household(id)
);


CREATE POLICY "Users can update their own profile"
ON public.profiles
FOR UPDATE
TO authenticated
USING (id = auth.uid())
WITH CHECK (id = auth.uid());


-- 2. HOUSEHOLDS

GRANT SELECT ON public.households TO authenticated;

GRANT UPDATE (name, description)
ON public.households TO authenticated;


CREATE POLICY "Members can view their households"
ON public.households
FOR SELECT
TO authenticated
USING (
    public.is_household_member(id)
);


CREATE POLICY "Owners can update their households"
ON public.households
FOR UPDATE
TO authenticated
USING (
    public.is_household_owner(id)
)
WITH CHECK (
    public.is_household_owner(id)
);


-- 3. HOUSEHOLD MEMBERS

GRANT SELECT ON public.household_members
TO authenticated;


CREATE POLICY "Members can view their roommates"
ON public.household_members
FOR SELECT
TO authenticated
USING (
    public.is_household_member(household_id)
);

-- No direct membership INSERT, UPDATE, or DELETE permissions.
-- Membership is managed through secure household functions.


-- 4. CHORES

GRANT SELECT, DELETE ON public.chores TO authenticated;

GRANT INSERT (
    household_id,
    title,
    description,
    assigned_to,
    due_date
)
ON public.chores TO authenticated;

GRANT UPDATE (
    title,
    description,
    assigned_to,
    due_date
)
ON public.chores TO authenticated;


CREATE POLICY "Members can view household chores"
ON public.chores
FOR SELECT
TO authenticated
USING (
    public.is_household_member(household_id)
);


CREATE POLICY "Members can create household chores"
ON public.chores
FOR INSERT
TO authenticated
WITH CHECK (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
);


CREATE POLICY "Creators can edit pending chores"
ON public.chores
FOR UPDATE
TO authenticated
USING (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
    AND status = 'pending'
)
WITH CHECK (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
    AND status = 'pending'
);


CREATE POLICY "Creators can delete pending chores"
ON public.chores
FOR DELETE
TO authenticated
USING (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
    AND status = 'pending'
);


-- Complete a chore securely.
-- Only the assigned roommate can complete it.

CREATE OR REPLACE FUNCTION public.complete_chore(
    p_chore_id UUID
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    UPDATE public.chores
    SET
        status = 'completed',
        completed_at = NOW()
    WHERE id = p_chore_id
        AND assigned_to = auth.uid()
        AND public.is_household_member(household_id)
        AND status = 'pending';

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Chore unavailable or already completed';
    END IF;
END;
$$;


REVOKE ALL ON FUNCTION public.complete_chore(UUID)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.complete_chore(UUID)
TO authenticated;


-- 5. EXPENSES

GRANT SELECT ON public.expenses TO authenticated;


CREATE POLICY "Members can view household expenses"
ON public.expenses
FOR SELECT
TO authenticated
USING (
    public.is_household_member(household_id)
);

-- Expense creation is handled in Migration 4.
-- Direct writes are restricted to preserve split accuracy.


-- 6. EXPENSE SPLITS

GRANT SELECT ON public.expense_splits TO authenticated;

CREATE POLICY "Members can view household expense splits"
ON public.expense_splits
FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.expenses AS expense
        WHERE expense.id = expense_splits.expense_id
        AND public.is_household_member(
            expense.household_id
        )
    )
);


-- 7. INVENTORY

GRANT SELECT, DELETE ON public.inventory_items
TO authenticated;

GRANT INSERT (
    household_id,
    name,
    category,
    quantity,
    unit,
    minimum_quantity
)
ON public.inventory_items TO authenticated;

GRANT UPDATE (
    name,
    category,
    quantity,
    unit,
    minimum_quantity
)
ON public.inventory_items TO authenticated;


CREATE POLICY "Members can view household inventory"
ON public.inventory_items
FOR SELECT
TO authenticated
USING (
    public.is_household_member(household_id)
);


CREATE POLICY "Members can add inventory items"
ON public.inventory_items
FOR INSERT
TO authenticated
WITH CHECK (
    public.is_household_member(household_id)
    AND added_by = auth.uid()
);


CREATE POLICY "Members can update inventory items"
ON public.inventory_items
FOR UPDATE
TO authenticated
USING (
    public.is_household_member(household_id)
)
WITH CHECK (
    public.is_household_member(household_id)
);


CREATE POLICY "Members can delete inventory items"
ON public.inventory_items
FOR DELETE
TO authenticated
USING (
    public.is_household_member(household_id)
);

-- 8. ANNOUNCEMENTS

GRANT SELECT, DELETE ON public.announcements
TO authenticated;

GRANT INSERT (
    household_id,
    title,
    message
)
ON public.announcements TO authenticated;

GRANT UPDATE (title, message)
ON public.announcements TO authenticated;


CREATE POLICY "Members can view announcements"
ON public.announcements
FOR SELECT
TO authenticated
USING (
    public.is_household_member(household_id)
);


CREATE POLICY "Members can create announcements"
ON public.announcements
FOR INSERT
TO authenticated
WITH CHECK (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
);


CREATE POLICY "Creators can update announcements"
ON public.announcements
FOR UPDATE
TO authenticated
USING (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
)
WITH CHECK (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
);


CREATE POLICY "Creators can delete announcements"
ON public.announcements
FOR DELETE
TO authenticated
USING (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
);


-- 9. CALENDAR EVENTS

GRANT SELECT, DELETE ON public.calendar_events
TO authenticated;

GRANT INSERT (
    household_id,
    title,
    description,
    start_time,
    end_time,
    location
)
ON public.calendar_events TO authenticated;

GRANT UPDATE (
    title,
    description,
    start_time,
    end_time,
    location
)
ON public.calendar_events TO authenticated;


CREATE POLICY "Members can view household events"
ON public.calendar_events
FOR SELECT
TO authenticated
USING (
    public.is_household_member(household_id)
);


CREATE POLICY "Members can create household events"
ON public.calendar_events
FOR INSERT
TO authenticated
WITH CHECK (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
);


CREATE POLICY "Creators can update calendar events"
ON public.calendar_events
FOR UPDATE
TO authenticated
USING (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
)
WITH CHECK (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
);


CREATE POLICY "Creators can delete calendar events"
ON public.calendar_events
FOR DELETE
TO authenticated
USING (
    public.is_household_member(household_id)
    AND created_by = auth.uid()
);

COMMIT;
