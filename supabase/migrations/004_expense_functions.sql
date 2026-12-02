
-- ============================================================
-- Migration 4: Expense Functions
-- Creates shared expenses and calculates equal splits.
-- All monetary values are stored in integer cents.
-- ============================================================

BEGIN;

-- Create an expense and its individual roommate shares.

CREATE OR REPLACE FUNCTION public.create_expense(
    p_household_id UUID,
    p_title TEXT,
    p_amount_cents BIGINT,
    p_paid_by UUID,
    p_participants UUID[],
    p_category TEXT DEFAULT 'other',
    p_notes TEXT DEFAULT NULL,
    p_due_date DATE DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    v_expense_id UUID;
    v_participant_count INTEGER;
    v_base_share BIGINT;
    v_remainder BIGINT;
BEGIN

    -- Verify authentication and household membership.

    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    IF NOT public.is_household_member(p_household_id) THEN
        RAISE EXCEPTION 'Household access denied';
    END IF;


    -- Validate expense information.

    IF p_title IS NULL OR trim(p_title) = '' THEN
        RAISE EXCEPTION 'Expense title is required';
    END IF;

    IF p_amount_cents IS NULL OR p_amount_cents <= 0 THEN
        RAISE EXCEPTION 'Expense amount must be positive';
    END IF;


    -- Verify that the payer belongs to the household.

    IF NOT EXISTS (
        SELECT 1
        FROM public.household_members
        WHERE household_id = p_household_id
        AND user_id = p_paid_by
    ) THEN
        RAISE EXCEPTION 'Invalid payer';
    END IF;


    -- Validate the list of participating roommates.

    v_participant_count :=
        COALESCE(cardinality(p_participants), 0);

    IF v_participant_count = 0 THEN
        RAISE EXCEPTION
            'At least one participant is required';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_participants) AS participant(user_id)
        WHERE participant.user_id IS NULL
    ) THEN
        RAISE EXCEPTION 'Invalid participant';
    END IF;


    -- Prevent duplicate participants.

    IF v_participant_count <> (
        SELECT COUNT(DISTINCT participant.user_id)
        FROM unnest(p_participants) AS participant(user_id)
    ) THEN
        RAISE EXCEPTION 'Duplicate participants';
    END IF;


    -- All participants must belong to the same household.

    IF EXISTS (
        SELECT 1
        FROM unnest(p_participants) AS participant(user_id)
        WHERE NOT EXISTS (
            SELECT 1
            FROM public.household_members AS member
            WHERE member.household_id = p_household_id
            AND member.user_id = participant.user_id
        )
    ) THEN
        RAISE EXCEPTION
            'All participants must belong to the household';
    END IF;


    -- Save the expense.

    INSERT INTO public.expenses (
        household_id,
        title,
        amount_cents,
        paid_by,
        created_by,
        category,
        notes,
        due_date
    )
    VALUES (
        p_household_id,
        trim(p_title),
        p_amount_cents,
        p_paid_by,
        auth.uid(),
        COALESCE(p_category, 'other'),
        p_notes,
        p_due_date
    )
    RETURNING id INTO v_expense_id;


    -- Calculate equal shares using integer arithmetic.

    v_base_share :=
        p_amount_cents / v_participant_count;

    v_remainder :=
        p_amount_cents % v_participant_count;


    -- Distribute any remaining cents deterministically.
    -- This guarantees that all shares add up to the total.

    INSERT INTO public.expense_splits (
        expense_id,
        user_id,
        amount_owed_cents
    )
    SELECT
        v_expense_id,
        participant.user_id,
        v_base_share +
            CASE
                WHEN ROW_NUMBER() OVER (
                    ORDER BY participant.user_id
                ) <= v_remainder
                THEN 1
                ELSE 0
            END
    FROM unnest(p_participants) AS participant(user_id);

    RETURN v_expense_id;
END;
$$;


-- Calculate the current user's household balances.
-- A payer's own share is excluded from outstanding debt.

CREATE OR REPLACE FUNCTION public.get_household_balance(
    p_household_id UUID
)
RETURNS TABLE (
    you_owe_cents BIGINT,
    you_are_owed_cents BIGINT
)
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN

    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    IF NOT public.is_household_member(p_household_id) THEN
        RAISE EXCEPTION 'Household access denied';
    END IF;

    RETURN QUERY
    SELECT
        COALESCE(
            SUM(split.amount_owed_cents)
            FILTER (
                WHERE split.user_id = auth.uid()
                AND expense.paid_by <> auth.uid()
            ),
            0
        )::BIGINT,

        COALESCE(
            SUM(split.amount_owed_cents)
            FILTER (
                WHERE expense.paid_by = auth.uid()
                AND split.user_id <> auth.uid()
            ),
            0
        )::BIGINT

    FROM public.expenses AS expense

    JOIN public.expense_splits AS split
        ON expense.id = split.expense_id

    WHERE expense.household_id = p_household_id;

END;
$$;


-- Restrict expense functions to authenticated users.

REVOKE ALL ON FUNCTION public.create_expense(
    UUID, TEXT, BIGINT, UUID, UUID[], TEXT, TEXT, DATE
)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.create_expense(
    UUID, TEXT, BIGINT, UUID, UUID[], TEXT, TEXT, DATE
)
TO authenticated;


REVOKE ALL ON FUNCTION public.get_household_balance(UUID)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.get_household_balance(UUID)
TO authenticated;

COMMIT;
