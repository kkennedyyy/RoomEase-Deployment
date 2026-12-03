//
//  SupabaseService.swift
//  RoomEase
//
//  The connection to the RoomEase Supabase project.
//  Created by Odom, Brice on 12/2/26.
//

import Foundation
import Supabase

// Never put the secret key or the database password here.
let supabase = SupabaseClient(
    supabaseURL: URL(string: "https://vzazluqawrvsheornwsi.supabase.co")!,
    supabaseKey: "sb_publishable_IWPpyVj1jk0URLtIKazXDQ_7Gf3BixY"
)
