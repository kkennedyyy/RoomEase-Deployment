
-- ============================================================
-- Migration 5: Realtime and Indexes
-- Supports shared data synchronization and efficient queries.
-- ============================================================

BEGIN;

-- Find households belonging to a user.

CREATE INDEX idx_household_members_user
ON public.household_members(user_id);


-- Retrieve household chores and assigned chores.

CREATE INDEX idx_chores_household
ON public.chores(household_id);

CREATE INDEX idx_chores_assigned_to
ON public.chores(assigned_to);


-- Retrieve household expenses and user expense shares.

CREATE INDEX idx_expenses_household
ON public.expenses(household_id);

CREATE INDEX idx_expense_splits_user
ON public.expense_splits(user_id);


-- Retrieve shared inventory, announcements, and events.

CREATE INDEX idx_inventory_household
ON public.inventory_items(household_id);

CREATE INDEX idx_announcements_household
ON public.announcements(household_id);

CREATE INDEX idx_calendar_household
ON public.calendar_events(household_id);


-- Automatically maintain updated_at timestamps.

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at := NOW();
    RETURN NEW;
END;
$$;

CREATE TRIGGER update_profile_timestamp
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER update_inventory_timestamp
BEFORE UPDATE ON public.inventory_items
FOR EACH ROW
EXECUTE FUNCTION public.set_updated_at();


-- Enable Supabase Realtime for shared household tables.
-- Check publication membership to avoid duplicate additions.

DO $$
DECLARE
    v_table TEXT;
BEGIN
    FOREACH v_table IN ARRAY ARRAY[
        'chores',
        'expenses',
        'expense_splits',
        'inventory_items',
        'announcements',
        'calendar_events'
    ]
    LOOP
        IF NOT EXISTS (
            SELECT 1
            FROM pg_publication_tables
            WHERE pubname = 'supabase_realtime'
            AND schemaname = 'public'
            AND tablename = v_table
        ) THEN
            EXECUTE format(
                'ALTER PUBLICATION supabase_realtime
                 ADD TABLE public.%I',
                v_table
            );
        END IF;
    END LOOP;
END;
$$;

COMMIT;
