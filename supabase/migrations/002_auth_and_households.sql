-- ============================================================
-- Migration 2: Authentication and Household Management
-- Creates user profiles and secure household functions.
-- ============================================================

BEGIN;

-- Automatically create a profile when a user registers.

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    INSERT INTO public.profiles (id, full_name)
    VALUES (
        NEW.id,
        COALESCE(
            NEW.raw_user_meta_data ->> 'full_name',
            NEW.raw_user_meta_data ->> 'display_name',
            ''
        )
    )
    ON CONFLICT (id) DO NOTHING;

    RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.handle_new_user()
FROM PUBLIC, anon, authenticated;

-- Run profile function after account registration

CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.handle_new_user();

-- Create profiles for accounts that existed before this migration.

INSERT INTO public.profiles (id, full_name)
SELECT
    id,
    COALESCE(
        raw_user_meta_data ->> 'full_name',
        raw_user_meta_data ->> 'display_name',
        ''
    )
FROM auth.users
ON CONFLICT (id) DO NOTHING;

-- Create a household and automatically add its creator
-- as the owner in one database transaction.

CREATE OR REPLACE FUNCTION public.create_household(
    p_name TEXT
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    v_user_id UUID := auth.uid();
    v_household_id UUID;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    IF p_name IS NULL OR trim(p_name) = '' THEN
        RAISE EXCEPTION 'Household name is required';
    END IF;

    INSERT INTO public.households (
        name,
        created_by
    )
    VALUES (
        trim(p_name),
        v_user_id
    )
    RETURNING id INTO v_household_id;

    INSERT INTO public.household_members (
        household_id,
        user_id,
        role
    )
    VALUES (
        v_household_id,
        v_user_id,
        'owner'
    );

    RETURN v_household_id;
END;
$$;


-- Join an existing household using its invitation code.

CREATE OR REPLACE FUNCTION public.join_household(
    p_invite_code TEXT
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    v_user_id UUID := auth.uid();
    v_household_id UUID;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    SELECT id
    INTO v_household_id
    FROM public.households
    WHERE invite_code = lower(trim(p_invite_code));

    IF v_household_id IS NULL THEN
        RAISE EXCEPTION 'Invalid invitation code';
    END IF;

    INSERT INTO public.household_members (
        household_id,
        user_id,
        role
    )
    VALUES (
        v_household_id,
        v_user_id,
        'member'
    )
    ON CONFLICT (household_id, user_id)
    DO NOTHING;

    RETURN v_household_id;
END;
$$;


-- Only authenticated users may call household functions.

REVOKE ALL ON FUNCTION public.create_household(TEXT)
FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION public.join_household(TEXT)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.create_household(TEXT)
TO authenticated;

GRANT EXECUTE ON FUNCTION public.join_household(TEXT)
TO authenticated;

COMMIT;