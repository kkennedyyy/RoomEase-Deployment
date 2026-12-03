-- ============================================================
-- Migration 1: Initial Schema
-- Creates the core tables required for the PoC.
-- Supabase Auth manages user credentials in auth.users.
-- ============================================================

BEGIN;
-- 1. PROFILES
-- Stores additional information about authenticated users

CREATE TABLE public.profiles (
    id UUID PRIMARY KEY
        REFERENCES auth.users(id) ON DELETE CASCADE,
    
    full_name TEXT NOT NULL DEFAULT '',
    avatar_url TEXT,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. HOUSEHOLDS
-- ============================================================
-- Represents a shared household 
-- An invitation code allows roommates to join.

CREATE TABLE public.households (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    name TEXT NOT NULL
        CHECK (length(trim(name)) > 0),
    
    description TEXT,

    invite_code TEXT NOT NULL UNIQUE
        DEFAULT replace(gen_random_uuid()::text, '-', ''),

    created_by UUID NOT NULL
        REFERENCES public.profiles(id),
    
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()

);
   
-- 3. HOUSEHOLD MEMBERS
-- Connects users to households.
-- Prevents duplicate household memberships.

CREATE TABLE public.household_members (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    household_id UUID NOT NULL
        REFERENCES public.households(id) ON DELETE CASCADE,

    user_id UUID NOT NULL
        REFERENCES public.profiles(id) ON DELETE CASCADE,

    role TEXT NOT NULL DEFAULT 'member'
        CHECK (role IN ('owner', 'member')),

    joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (household_id, user_id)
);


-- 4. CHORES
-- Stores household tasks, assignments, due dates, and completion information

CREATE TABLE public.chores (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    household_id UUID NOT NULL
        REFERENCES public.households(id) ON DELETE CASCADE,

    title TEXT NOT NULL
        CHECK (length(trim(title)) > 0),

    description TEXT,

    assigned_to UUID NOT NULL,

    created_by UUID NOT NULL DEFAULT auth.uid(),

    due_date TIMESTAMPTZ NOT NULL,

    status TEXT NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'completed')),

    completed_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    FOREIGN KEY (household_id, assigned_to)
        REFERENCES public.household_members(
            household_id, user_id
        ),

    FOREIGN KEY (household_id, created_by)
        REFERENCES public.household_members(
            household_id, user_id
        ),

    CHECK (
        (status = 'pending' AND completed_at IS NULL)
        OR
        (status = 'completed' AND completed_at IS NOT NULL)
    )
);

-- 5. EXPENSES
-- Stores shared expenses and bill deadlines.

CREATE TABLE public.expenses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    household_id UUID NOT NULL
        REFERENCES public.households(id) ON DELETE CASCADE,

    title TEXT NOT NULL
        CHECK (length(trim(title)) > 0),

    amount_cents BIGINT NOT NULL
        CHECK (amount_cents > 0),

    category TEXT NOT NULL DEFAULT 'other',

    paid_by UUID NOT NULL,

    created_by UUID NOT NULL DEFAULT auth.uid(),

    expense_date DATE NOT NULL DEFAULT CURRENT_DATE,

    due_date DATE,

    notes TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    FOREIGN KEY (household_id, paid_by)
        REFERENCES public.household_members(
            household_id, user_id
        ),

    FOREIGN KEY (household_id, created_by)
        REFERENCES public.household_members(
            household_id, user_id
        )
);

-- 6. EXPENSE SPLITS
-- Stores each participating roommate's share.
-- The expense creation function calculates these amounts.


CREATE TABLE public.expense_splits (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    expense_id UUID NOT NULL
        REFERENCES public.expenses(id) ON DELETE CASCADE,

    user_id UUID NOT NULL
        REFERENCES public.profiles(id),

    amount_owed_cents BIGINT NOT NULL
        CHECK (amount_owed_cents >= 0),

    UNIQUE (expense_id, user_id)
);



-- 7. INVENTORY ITEMS
-- Tracks shared household supplies.
-- Low stock is determined using minimum_quantity.

CREATE TABLE public.inventory_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    household_id UUID NOT NULL
        REFERENCES public.households(id) ON DELETE CASCADE,

    name TEXT NOT NULL
        CHECK (length(trim(name)) > 0),

    category TEXT NOT NULL DEFAULT 'other',

    quantity INTEGER NOT NULL DEFAULT 0
        CHECK (quantity >= 0),

    unit TEXT NOT NULL DEFAULT 'units',

    minimum_quantity INTEGER NOT NULL DEFAULT 0
        CHECK (minimum_quantity >= 0),

    added_by UUID NOT NULL DEFAULT auth.uid(),

    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    FOREIGN KEY (household_id, added_by)
        REFERENCES public.household_members(
            household_id, user_id
        )
);

-- 8. ANNOUNCEMENTS
-- Stores messages shared with household members.

CREATE TABLE public.announcements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    household_id UUID NOT NULL
        REFERENCES public.households(id) ON DELETE CASCADE,

    title TEXT NOT NULL
        CHECK (length(trim(title)) > 0),

    message TEXT NOT NULL
        CHECK (length(trim(message)) > 0),

    created_by UUID NOT NULL DEFAULT auth.uid(),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    FOREIGN KEY (household_id, created_by)
        REFERENCES public.household_members(
            household_id, user_id
        )
);


-- 9. CALENDAR EVENTS
-- Stores manually created household events.
-- Chore and expense deadlines can be retrieved separately.

CREATE TABLE public.calendar_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    household_id UUID NOT NULL
        REFERENCES public.households(id) ON DELETE CASCADE,

    title TEXT NOT NULL
        CHECK (length(trim(title)) > 0),

    description TEXT,

    start_time TIMESTAMPTZ NOT NULL,

    end_time TIMESTAMPTZ NOT NULL,

    location TEXT,

    created_by UUID NOT NULL DEFAULT auth.uid(),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    FOREIGN KEY (household_id, created_by)
        REFERENCES public.household_members(
            household_id, user_id
        ),

    CHECK (end_time > start_time)
);

-- Enable Row Level Security before exposing any data.
-- Access policies will be added in Migration 3.

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.households ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.household_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.expenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.expense_splits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.inventory_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.calendar_events ENABLE ROW LEVEL SECURITY;

COMMIT;
