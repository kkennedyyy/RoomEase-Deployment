-- ============================================================
-- RoomEase Database Schema

-- Description:
-- Creates the database tables for the RoomEase app.
-- Includes user profiles, households, invitations, chores
-- expenses, bills, inventory, and shared calendar events.

-- Authentication is handled by Supabase Auth (auth.users0
-- RLS is enabled 
-- Access policies will be defined in a seperate file
-- ============================================================


CREATE TABLE public.profiles (
