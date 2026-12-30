export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "14.18"
  }
  public: {
    Tables: {
      account_parental_pins: {
        Row: {
          created_at: string
          failed_attempts: number
          locked_until: string | null
          pin_hash: string | null
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          failed_attempts?: number
          locked_until?: string | null
          pin_hash?: string | null
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          failed_attempts?: number
          locked_until?: string | null
          pin_hash?: string | null
          updated_at?: string
          user_id?: string
        }
        Relationships: []
      }
      account_profiles: {
        Row: {
          avatar: string | null
          created_at: string
          id: string
          is_kids: boolean
          is_main: boolean
          name: string
          pin_locked: boolean
          sort_order: number
          updated_at: string
          user_id: string
          _profile_json: Json | null
        }
        ComputedFields: "_profile_json"
        Insert: {
          avatar?: string | null
          created_at?: string
          id?: string
          is_kids?: boolean
          is_main?: boolean
          name: string
          pin_locked?: boolean
          sort_order?: number
          updated_at?: string
          user_id: string
        }
        Update: {
          avatar?: string | null
          created_at?: string
          id?: string
          is_kids?: boolean
          is_main?: boolean
          name?: string
          pin_locked?: boolean
          sort_order?: number
          updated_at?: string
          user_id?: string
        }
        Relationships: []
      }
      ad_placements: {
        Row: {
          created_at: string
          description: string
          id: string
          is_enabled: boolean
          key: string
          name: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          description?: string
          id?: string
          is_enabled?: boolean
          key: string
          name: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          description?: string
          id?: string
          is_enabled?: boolean
          key?: string
          name?: string
          updated_at?: string
        }
        Relationships: []
      }
      admin_permissions: {
        Row: {
          description: string
          key: string
          module: string
        }
        ComputedFields: never
        Insert: {
          description: string
          key: string
          module: string
        }
        Update: {
          description?: string
          key?: string
          module?: string
        }
        Relationships: []
      }
      admin_role_permissions: {
        Row: {
          permission_key: string
          role_id: string
        }
        ComputedFields: never
        Insert: {
          permission_key: string
          role_id: string
        }
        Update: {
          permission_key?: string
          role_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "admin_role_permissions_permission_key_fkey"
            columns: ["permission_key"]
            isOneToOne: false
            referencedRelation: "admin_permissions"
            referencedColumns: ["key"]
          },
          {
            foreignKeyName: "admin_role_permissions_role_id_fkey"
            columns: ["role_id"]
            isOneToOne: false
            referencedRelation: "admin_roles"
            referencedColumns: ["id"]
          },
        ]
      }
      admin_roles: {
        Row: {
          created_at: string
          description: string | null
          id: string
          is_system: boolean
          key: string
          name: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          description?: string | null
          id?: string
          is_system?: boolean
          key: string
          name: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          description?: string | null
          id?: string
          is_system?: boolean
          key?: string
          name?: string
          updated_at?: string
        }
        Relationships: []
      }
      admin_user_roles: {
        Row: {
          created_at: string
          created_by: string | null
          is_active: boolean
          role_id: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          created_by?: string | null
          is_active?: boolean
          role_id: string
          user_id: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          is_active?: boolean
          role_id?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "admin_user_roles_role_id_fkey"
            columns: ["role_id"]
            isOneToOne: false
            referencedRelation: "admin_roles"
            referencedColumns: ["id"]
          },
        ]
      }
      ads: {
        Row: {
          action_type: string
          action_value: string | null
          countries: string[] | null
          created_at: string
          cta_label: string | null
          ends_at: string | null
          frequency_cap: number
          id: string
          image_url: string
          image_url_tv: string | null
          is_enabled: boolean
          item_kind: string | null
          name: string
          panel_item_id: string | null
          panel_key: string | null
          placement_id: string
          plan_keys: string[] | null
          platforms: string[] | null
          priority: number
          requires_login: boolean
          sort_order: number
          starts_at: string | null
          tmdb_id: number | null
          updated_at: string
          updated_by: string | null
        }
        ComputedFields: never
        Insert: {
          action_type?: string
          action_value?: string | null
          countries?: string[] | null
          created_at?: string
          cta_label?: string | null
          ends_at?: string | null
          frequency_cap?: number
          id?: string
          image_url: string
          image_url_tv?: string | null
          is_enabled?: boolean
          item_kind?: string | null
          name: string
          panel_item_id?: string | null
          panel_key?: string | null
          placement_id: string
          plan_keys?: string[] | null
          platforms?: string[] | null
          priority?: number
          requires_login?: boolean
          sort_order?: number
          starts_at?: string | null
          tmdb_id?: number | null
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          action_type?: string
          action_value?: string | null
          countries?: string[] | null
          created_at?: string
          cta_label?: string | null
          ends_at?: string | null
          frequency_cap?: number
          id?: string
          image_url?: string
          image_url_tv?: string | null
          is_enabled?: boolean
          item_kind?: string | null
          name?: string
          panel_item_id?: string | null
          panel_key?: string | null
          placement_id?: string
          plan_keys?: string[] | null
          platforms?: string[] | null
          priority?: number
          requires_login?: boolean
          sort_order?: number
          starts_at?: string | null
          tmdb_id?: number | null
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "ads_placement_id_fkey"
            columns: ["placement_id"]
            isOneToOne: false
            referencedRelation: "ad_placements"
            referencedColumns: ["id"]
          },
        ]
      }
      analytics_daily: {
        Row: {
          count: number
          day: string
          error_kind: string
          event: string
          kind: string
          panel_type: string
          platform: string
        }
        ComputedFields: never
        Insert: {
          count?: number
          day: string
          error_kind?: string
          event: string
          kind?: string
          panel_type?: string
          platform?: string
        }
        Update: {
          count?: number
          day?: string
          error_kind?: string
          event?: string
          kind?: string
          panel_type?: string
          platform?: string
        }
        Relationships: []
      }
      analytics_device_days: {
        Row: {
          day: string
          device_id: string
          panel_type: string
          platform: string
        }
        ComputedFields: never
        Insert: {
          day: string
          device_id: string
          panel_type?: string
          platform: string
        }
        Update: {
          day?: string
          device_id?: string
          panel_type?: string
          platform?: string
        }
        Relationships: []
      }
      analytics_events: {
        Row: {
          app_version: string | null
          created_at: string
          device_id: string
          error_kind: string | null
          event: string
          id: number
          kind: string | null
          occurred_at: string
          panel_item_id: string | null
          panel_type: string | null
          platform: string
          title: string | null
          tmdb_id: number | null
          user_id: string | null
        }
        ComputedFields: never
        Insert: {
          app_version?: string | null
          created_at?: string
          device_id: string
          error_kind?: string | null
          event: string
          id?: never
          kind?: string | null
          occurred_at: string
          panel_item_id?: string | null
          panel_type?: string | null
          platform: string
          title?: string | null
          tmdb_id?: number | null
          user_id?: string | null
        }
        Update: {
          app_version?: string | null
          created_at?: string
          device_id?: string
          error_kind?: string | null
          event?: string
          id?: never
          kind?: string | null
          occurred_at?: string
          panel_item_id?: string | null
          panel_type?: string | null
          platform?: string
          title?: string | null
          tmdb_id?: number | null
          user_id?: string | null
        }
        Relationships: []
      }
      analytics_title_daily: {
        Row: {
          day: string
          kind: string
          panel_item_id: string | null
          plays: number
          title: string
          title_key: string
          tmdb_id: number | null
        }
        ComputedFields: never
        Insert: {
          day: string
          kind: string
          panel_item_id?: string | null
          plays?: number
          title: string
          title_key: string
          tmdb_id?: number | null
        }
        Update: {
          day?: string
          kind?: string
          panel_item_id?: string | null
          plays?: number
          title?: string
          title_key?: string
          tmdb_id?: number | null
        }
        Relationships: []
      }
      app_downloads: {
        Row: {
          created_at: string
          file_url: string | null
          id: string
          is_primary: boolean
          is_published: boolean
          label: string
          min_os: string | null
          platform: string
          release_notes: string | null
          sha256: string | null
          size_bytes: number | null
          sort_order: number
          store_url: string | null
          updated_at: string
          updated_by: string | null
          version: string | null
          version_code: number | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          file_url?: string | null
          id?: string
          is_primary?: boolean
          is_published?: boolean
          label: string
          min_os?: string | null
          platform: string
          release_notes?: string | null
          sha256?: string | null
          size_bytes?: number | null
          sort_order?: number
          store_url?: string | null
          updated_at?: string
          updated_by?: string | null
          version?: string | null
          version_code?: number | null
        }
        Update: {
          created_at?: string
          file_url?: string | null
          id?: string
          is_primary?: boolean
          is_published?: boolean
          label?: string
          min_os?: string | null
          platform?: string
          release_notes?: string | null
          sha256?: string | null
          size_bytes?: number | null
          sort_order?: number
          store_url?: string | null
          updated_at?: string
          updated_by?: string | null
          version?: string | null
          version_code?: number | null
        }
        Relationships: []
      }
      app_logs: {
        Row: {
          app_version: string | null
          created_at: string
          device_id: string
          device_model: string | null
          id: number
          logged_at: string
          message: string
          platform: string
          session_id: string
          tag: string
          user_id: string | null
        }
        ComputedFields: never
        Insert: {
          app_version?: string | null
          created_at?: string
          device_id: string
          device_model?: string | null
          id?: never
          logged_at: string
          message: string
          platform: string
          session_id: string
          tag: string
          user_id?: string | null
        }
        Update: {
          app_version?: string | null
          created_at?: string
          device_id?: string
          device_model?: string | null
          id?: never
          logged_at?: string
          message?: string
          platform?: string
          session_id?: string
          tag?: string
          user_id?: string | null
        }
        Relationships: []
      }
      app_settings: {
        Row: {
          category: string
          default_value: NonNullable<Json>
          description: string
          is_public: boolean
          key: string
          updated_at: string
          updated_by: string | null
          validation: NonNullable<Json>
          value: NonNullable<Json>
          value_type: string
        }
        ComputedFields: never
        Insert: {
          category: string
          default_value: NonNullable<Json>
          description: string
          is_public?: boolean
          key: string
          updated_at?: string
          updated_by?: string | null
          validation?: NonNullable<Json>
          value: NonNullable<Json>
          value_type: string
        }
        Update: {
          category?: string
          default_value?: NonNullable<Json>
          description?: string
          is_public?: boolean
          key?: string
          updated_at?: string
          updated_by?: string | null
          validation?: NonNullable<Json>
          value?: NonNullable<Json>
          value_type?: string
        }
        Relationships: []
      }
      app_themes: {
        Row: {
          created_at: string
          id: string
          is_active: boolean
          name: string
          tokens: NonNullable<Json>
          updated_at: string
          updated_by: string | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: string
          is_active?: boolean
          name: string
          tokens: NonNullable<Json>
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          created_at?: string
          id?: string
          is_active?: boolean
          name?: string
          tokens?: NonNullable<Json>
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: []
      }
      app_versions: {
        Row: {
          latest_version: string | null
          min_version: string
          platform: string
          recommended_version: string | null
          release_notes: string | null
          update_url: string | null
          updated_at: string
          updated_by: string | null
        }
        ComputedFields: never
        Insert: {
          latest_version?: string | null
          min_version?: string
          platform: string
          recommended_version?: string | null
          release_notes?: string | null
          update_url?: string | null
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          latest_version?: string | null
          min_version?: string
          platform?: string
          recommended_version?: string | null
          release_notes?: string | null
          update_url?: string | null
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: []
      }
      audit_logs: {
        Row: {
          action: string
          actor_id: string | null
          after: Json | null
          before: Json | null
          created_at: string
          entity: string
          entity_id: string | null
          id: number
          meta: Json | null
        }
        ComputedFields: never
        Insert: {
          action: string
          actor_id?: string | null
          after?: Json | null
          before?: Json | null
          created_at?: string
          entity: string
          entity_id?: string | null
          id?: never
          meta?: Json | null
        }
        Update: {
          action?: string
          actor_id?: string | null
          after?: Json | null
          before?: Json | null
          created_at?: string
          entity?: string
          entity_id?: string | null
          id?: never
          meta?: Json | null
        }
        Relationships: []
      }
      banners: {
        Row: {
          action_type: string
          action_value: string | null
          countries: string[] | null
          created_at: string
          cta_label: string | null
          ends_at: string | null
          id: string
          image_url: string
          image_url_tv: string | null
          is_enabled: boolean
          item_kind: string | null
          panel_item_id: string | null
          panel_key: string | null
          platforms: string[] | null
          requires_login: boolean
          sort_order: number
          starts_at: string | null
          subtitle: string | null
          title: string
          tmdb_id: number | null
          updated_at: string
          updated_by: string | null
        }
        ComputedFields: never
        Insert: {
          action_type?: string
          action_value?: string | null
          countries?: string[] | null
          created_at?: string
          cta_label?: string | null
          ends_at?: string | null
          id?: string
          image_url: string
          image_url_tv?: string | null
          is_enabled?: boolean
          item_kind?: string | null
          panel_item_id?: string | null
          panel_key?: string | null
          platforms?: string[] | null
          requires_login?: boolean
          sort_order?: number
          starts_at?: string | null
          subtitle?: string | null
          title: string
          tmdb_id?: number | null
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          action_type?: string
          action_value?: string | null
          countries?: string[] | null
          created_at?: string
          cta_label?: string | null
          ends_at?: string | null
          id?: string
          image_url?: string
          image_url_tv?: string | null
          is_enabled?: boolean
          item_kind?: string | null
          panel_item_id?: string | null
          panel_key?: string | null
          platforms?: string[] | null
          requires_login?: boolean
          sort_order?: number
          starts_at?: string | null
          subtitle?: string | null
          title?: string
          tmdb_id?: number | null
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: []
      }
      config_versions: {
        Row: {
          notes: string | null
          published_at: string
          published_by: string | null
          snapshot: NonNullable<Json>
          version: number
        }
        ComputedFields: never
        Insert: {
          notes?: string | null
          published_at?: string
          published_by?: string | null
          snapshot: NonNullable<Json>
          version?: never
        }
        Update: {
          notes?: string | null
          published_at?: string
          published_by?: string | null
          snapshot?: NonNullable<Json>
          version?: never
        }
        Relationships: []
      }
      countries: {
        Row: {
          code: string
          name: string
        }
        ComputedFields: never
        Insert: {
          code: string
          name: string
        }
        Update: {
          code?: string
          name?: string
        }
        Relationships: []
      }
      coupon_redemptions: {
        Row: {
          coupon_id: string
          created_at: string
          days: number
          id: string
          plan_id: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          coupon_id: string
          created_at?: string
          days: number
          id?: string
          plan_id: string
          user_id: string
        }
        Update: {
          coupon_id?: string
          created_at?: string
          days?: number
          id?: string
          plan_id?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "coupon_redemptions_coupon_id_fkey"
            columns: ["coupon_id"]
            isOneToOne: false
            referencedRelation: "coupons"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "coupon_redemptions_plan_id_fkey"
            columns: ["plan_id"]
            isOneToOne: false
            referencedRelation: "plans"
            referencedColumns: ["id"]
          },
        ]
      }
      coupon_settings: {
        Row: {
          id: number
          referral_days: number
          referral_max_redemptions: number | null
          referral_plan_id: string | null
          referral_reward_days: number
          referrals_enabled: boolean
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          id?: number
          referral_days?: number
          referral_max_redemptions?: number | null
          referral_plan_id?: string | null
          referral_reward_days?: number
          referrals_enabled?: boolean
          updated_at?: string
        }
        Update: {
          id?: number
          referral_days?: number
          referral_max_redemptions?: number | null
          referral_plan_id?: string | null
          referral_reward_days?: number
          referrals_enabled?: boolean
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "coupon_settings_referral_plan_id_fkey"
            columns: ["referral_plan_id"]
            isOneToOne: false
            referencedRelation: "plans"
            referencedColumns: ["id"]
          },
        ]
      }
      coupons: {
        Row: {
          code: string
          created_at: string
          created_by: string | null
          duration_days: number
          ends_at: string | null
          id: string
          is_active: boolean
          kind: string
          max_per_user: number
          max_redemptions: number | null
          note: string | null
          owner_user_id: string | null
          plan_id: string
          redeemed_count: number
          reward_days: number
          starts_at: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          code: string
          created_at?: string
          created_by?: string | null
          duration_days: number
          ends_at?: string | null
          id?: string
          is_active?: boolean
          kind: string
          max_per_user?: number
          max_redemptions?: number | null
          note?: string | null
          owner_user_id?: string | null
          plan_id: string
          redeemed_count?: number
          reward_days?: number
          starts_at?: string | null
          updated_at?: string
        }
        Update: {
          code?: string
          created_at?: string
          created_by?: string | null
          duration_days?: number
          ends_at?: string | null
          id?: string
          is_active?: boolean
          kind?: string
          max_per_user?: number
          max_redemptions?: number | null
          note?: string | null
          owner_user_id?: string | null
          plan_id?: string
          redeemed_count?: number
          reward_days?: number
          starts_at?: string | null
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "coupons_plan_id_fkey"
            columns: ["plan_id"]
            isOneToOne: false
            referencedRelation: "plans"
            referencedColumns: ["id"]
          },
        ]
      }
      entitlement_events: {
        Row: {
          action: string
          actor_id: string | null
          after: Json | null
          before: Json | null
          created_at: string
          id: number
          note: string | null
          plan_id: string | null
          user_id: string
        }
        ComputedFields: never
        Insert: {
          action: string
          actor_id?: string | null
          after?: Json | null
          before?: Json | null
          created_at?: string
          id?: never
          note?: string | null
          plan_id?: string | null
          user_id: string
        }
        Update: {
          action?: string
          actor_id?: string | null
          after?: Json | null
          before?: Json | null
          created_at?: string
          id?: never
          note?: string | null
          plan_id?: string | null
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "entitlement_events_plan_id_fkey"
            columns: ["plan_id"]
            isOneToOne: false
            referencedRelation: "plans"
            referencedColumns: ["id"]
          },
        ]
      }
      feature_flags: {
        Row: {
          description: string
          enabled: boolean
          ends_at: string | null
          is_public: boolean
          key: string
          max_app_version: string | null
          min_app_version: string | null
          name: string
          platforms: string[] | null
          starts_at: string | null
          updated_at: string
          updated_by: string | null
        }
        ComputedFields: never
        Insert: {
          description: string
          enabled?: boolean
          ends_at?: string | null
          is_public?: boolean
          key: string
          max_app_version?: string | null
          min_app_version?: string | null
          name: string
          platforms?: string[] | null
          starts_at?: string | null
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          description?: string
          enabled?: boolean
          ends_at?: string | null
          is_public?: boolean
          key?: string
          max_app_version?: string | null
          min_app_version?: string | null
          name?: string
          platforms?: string[] | null
          starts_at?: string | null
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: []
      }
      feature_overrides: {
        Row: {
          created_at: string
          created_by: string | null
          enabled: boolean
          ends_at: string | null
          flag_key: string
          id: string
          starts_at: string | null
          target_type: string
          target_value: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          created_by?: string | null
          enabled: boolean
          ends_at?: string | null
          flag_key: string
          id?: string
          starts_at?: string | null
          target_type: string
          target_value: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          enabled?: boolean
          ends_at?: string | null
          flag_key?: string
          id?: string
          starts_at?: string | null
          target_type?: string
          target_value?: string
        }
        Relationships: [
          {
            foreignKeyName: "feature_overrides_flag_key_fkey"
            columns: ["flag_key"]
            isOneToOne: false
            referencedRelation: "feature_flags"
            referencedColumns: ["key"]
          },
        ]
      }
      genres: {
        Row: {
          id: number
          name: string
          slug: string
          tmdb_id: number | null
        }
        ComputedFields: never
        Insert: {
          id?: never
          name: string
          slug: string
          tmdb_id?: number | null
        }
        Update: {
          id?: never
          name?: string
          slug?: string
          tmdb_id?: number | null
        }
        Relationships: []
      }
      global_channels: {
        Row: {
          aliases: string[]
          category: string | null
          country: string | null
          created_at: string
          epg_channel_id: string | null
          id: string
          is_published: boolean
          language: string | null
          locked_fields: string[]
          logo_url: string | null
          name: string
          name_norm: string | null
          quality: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          aliases?: string[]
          category?: string | null
          country?: string | null
          created_at?: string
          epg_channel_id?: string | null
          id?: string
          is_published?: boolean
          language?: string | null
          locked_fields?: string[]
          logo_url?: string | null
          name: string
          name_norm?: never
          quality?: string | null
          updated_at?: string
        }
        Update: {
          aliases?: string[]
          category?: string | null
          country?: string | null
          created_at?: string
          epg_channel_id?: string | null
          id?: string
          is_published?: boolean
          language?: string | null
          locked_fields?: string[]
          logo_url?: string | null
          name?: string
          name_norm?: never
          quality?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      global_episodes: {
        Row: {
          air_date: string | null
          episode_number: number
          id: string
          locked_fields: string[]
          name: string | null
          overview: string | null
          runtime_min: number | null
          season_id: string | null
          season_number: number
          series_id: string
          still_path: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          air_date?: string | null
          episode_number: number
          id?: string
          locked_fields?: string[]
          name?: string | null
          overview?: string | null
          runtime_min?: number | null
          season_id?: string | null
          season_number: number
          series_id: string
          still_path?: string | null
          updated_at?: string
        }
        Update: {
          air_date?: string | null
          episode_number?: number
          id?: string
          locked_fields?: string[]
          name?: string | null
          overview?: string | null
          runtime_min?: number | null
          season_id?: string | null
          season_number?: number
          series_id?: string
          still_path?: string | null
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "global_episodes_season_id_fkey"
            columns: ["season_id"]
            isOneToOne: false
            referencedRelation: "global_seasons"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "global_episodes_series_id_fkey"
            columns: ["series_id"]
            isOneToOne: false
            referencedRelation: "global_series"
            referencedColumns: ["id"]
          },
        ]
      }
      global_movies: {
        Row: {
          adult: boolean
          backdrop_path: string | null
          certification: string | null
          countries: string[] | null
          created_at: string
          credits: NonNullable<Json>
          fetched_at: string | null
          id: string
          imdb_id: string | null
          is_published: boolean
          locked_fields: string[]
          logo_path: string | null
          metadata_source: string
          original_language: string | null
          original_title: string | null
          overview: string | null
          popularity: number | null
          poster_path: string | null
          rating: number | null
          release_date: string | null
          runtime_min: number | null
          tagline: string | null
          title: string
          title_norm: string | null
          tmdb_id: number | null
          trailer_youtube: string | null
          updated_at: string
          vote_count: number | null
          year: number | null
        }
        ComputedFields: never
        Insert: {
          adult?: boolean
          backdrop_path?: string | null
          certification?: string | null
          countries?: string[] | null
          created_at?: string
          credits?: NonNullable<Json>
          fetched_at?: string | null
          id?: string
          imdb_id?: string | null
          is_published?: boolean
          locked_fields?: string[]
          logo_path?: string | null
          metadata_source?: string
          original_language?: string | null
          original_title?: string | null
          overview?: string | null
          popularity?: number | null
          poster_path?: string | null
          rating?: number | null
          release_date?: string | null
          runtime_min?: number | null
          tagline?: string | null
          title: string
          title_norm?: never
          tmdb_id?: number | null
          trailer_youtube?: string | null
          updated_at?: string
          vote_count?: number | null
          year?: never
        }
        Update: {
          adult?: boolean
          backdrop_path?: string | null
          certification?: string | null
          countries?: string[] | null
          created_at?: string
          credits?: NonNullable<Json>
          fetched_at?: string | null
          id?: string
          imdb_id?: string | null
          is_published?: boolean
          locked_fields?: string[]
          logo_path?: string | null
          metadata_source?: string
          original_language?: string | null
          original_title?: string | null
          overview?: string | null
          popularity?: number | null
          poster_path?: string | null
          rating?: number | null
          release_date?: string | null
          runtime_min?: number | null
          tagline?: string | null
          title?: string
          title_norm?: never
          tmdb_id?: number | null
          trailer_youtube?: string | null
          updated_at?: string
          vote_count?: number | null
          year?: never
        }
        Relationships: []
      }
      global_seasons: {
        Row: {
          air_date: string | null
          episode_count: number | null
          id: string
          locked_fields: string[]
          name: string | null
          overview: string | null
          poster_path: string | null
          season_number: number
          series_id: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          air_date?: string | null
          episode_count?: number | null
          id?: string
          locked_fields?: string[]
          name?: string | null
          overview?: string | null
          poster_path?: string | null
          season_number: number
          series_id: string
          updated_at?: string
        }
        Update: {
          air_date?: string | null
          episode_count?: number | null
          id?: string
          locked_fields?: string[]
          name?: string | null
          overview?: string | null
          poster_path?: string | null
          season_number?: number
          series_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "global_seasons_series_id_fkey"
            columns: ["series_id"]
            isOneToOne: false
            referencedRelation: "global_series"
            referencedColumns: ["id"]
          },
        ]
      }
      global_series: {
        Row: {
          adult: boolean
          backdrop_path: string | null
          certification: string | null
          countries: string[] | null
          created_at: string
          credits: NonNullable<Json>
          episode_count: number | null
          fetched_at: string | null
          first_air_date: string | null
          id: string
          imdb_id: string | null
          is_published: boolean
          last_air_date: string | null
          locked_fields: string[]
          logo_path: string | null
          metadata_source: string
          original_language: string | null
          original_title: string | null
          overview: string | null
          popularity: number | null
          poster_path: string | null
          rating: number | null
          season_count: number | null
          status: string | null
          title: string
          title_norm: string | null
          tmdb_id: number | null
          trailer_youtube: string | null
          updated_at: string
          vote_count: number | null
          year: number | null
        }
        ComputedFields: never
        Insert: {
          adult?: boolean
          backdrop_path?: string | null
          certification?: string | null
          countries?: string[] | null
          created_at?: string
          credits?: NonNullable<Json>
          episode_count?: number | null
          fetched_at?: string | null
          first_air_date?: string | null
          id?: string
          imdb_id?: string | null
          is_published?: boolean
          last_air_date?: string | null
          locked_fields?: string[]
          logo_path?: string | null
          metadata_source?: string
          original_language?: string | null
          original_title?: string | null
          overview?: string | null
          popularity?: number | null
          poster_path?: string | null
          rating?: number | null
          season_count?: number | null
          status?: string | null
          title: string
          title_norm?: never
          tmdb_id?: number | null
          trailer_youtube?: string | null
          updated_at?: string
          vote_count?: number | null
          year?: never
        }
        Update: {
          adult?: boolean
          backdrop_path?: string | null
          certification?: string | null
          countries?: string[] | null
          created_at?: string
          credits?: NonNullable<Json>
          episode_count?: number | null
          fetched_at?: string | null
          first_air_date?: string | null
          id?: string
          imdb_id?: string | null
          is_published?: boolean
          last_air_date?: string | null
          locked_fields?: string[]
          logo_path?: string | null
          metadata_source?: string
          original_language?: string | null
          original_title?: string | null
          overview?: string | null
          popularity?: number | null
          poster_path?: string | null
          rating?: number | null
          season_count?: number | null
          status?: string | null
          title?: string
          title_norm?: never
          tmdb_id?: number | null
          trailer_youtube?: string | null
          updated_at?: string
          vote_count?: number | null
          year?: never
        }
        Relationships: []
      }
      home_section_items: {
        Row: {
          created_at: string
          deep_link: string | null
          id: string
          image_url: string | null
          item_kind: string
          match_title: string | null
          panel_item_id: string | null
          panel_key: string | null
          section_id: string
          sort_order: number
          title: string | null
          tmdb_id: number | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          deep_link?: string | null
          id?: string
          image_url?: string | null
          item_kind: string
          match_title?: string | null
          panel_item_id?: string | null
          panel_key?: string | null
          section_id: string
          sort_order?: number
          title?: string | null
          tmdb_id?: number | null
        }
        Update: {
          created_at?: string
          deep_link?: string | null
          id?: string
          image_url?: string | null
          item_kind?: string
          match_title?: string | null
          panel_item_id?: string | null
          panel_key?: string | null
          section_id?: string
          sort_order?: number
          title?: string | null
          tmdb_id?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "home_section_items_section_id_fkey"
            columns: ["section_id"]
            isOneToOne: false
            referencedRelation: "home_sections"
            referencedColumns: ["id"]
          },
        ]
      }
      home_sections: {
        Row: {
          content_kind: string | null
          countries: string[] | null
          created_at: string
          ends_at: string | null
          id: string
          is_enabled: boolean
          item_limit: number
          layout: string
          params: NonNullable<Json>
          platforms: string[] | null
          requires_login: boolean
          section_type: string
          sort_order: number
          source: string
          starts_at: string | null
          subtitle: string | null
          title: string
          top10_list_id: string | null
          updated_at: string
          updated_by: string | null
        }
        ComputedFields: never
        Insert: {
          content_kind?: string | null
          countries?: string[] | null
          created_at?: string
          ends_at?: string | null
          id?: string
          is_enabled?: boolean
          item_limit?: number
          layout?: string
          params?: NonNullable<Json>
          platforms?: string[] | null
          requires_login?: boolean
          section_type: string
          sort_order?: number
          source?: string
          starts_at?: string | null
          subtitle?: string | null
          title: string
          top10_list_id?: string | null
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          content_kind?: string | null
          countries?: string[] | null
          created_at?: string
          ends_at?: string | null
          id?: string
          is_enabled?: boolean
          item_limit?: number
          layout?: string
          params?: NonNullable<Json>
          platforms?: string[] | null
          requires_login?: boolean
          section_type?: string
          sort_order?: number
          source?: string
          starts_at?: string | null
          subtitle?: string | null
          title?: string
          top10_list_id?: string | null
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "home_sections_top10_fk"
            columns: ["top10_list_id"]
            isOneToOne: false
            referencedRelation: "top10_lists"
            referencedColumns: ["id"]
          },
        ]
      }
      languages: {
        Row: {
          code: string
          name: string
        }
        ComputedFields: never
        Insert: {
          code: string
          name: string
        }
        Update: {
          code?: string
          name?: string
        }
        Relationships: []
      }
      maintenance_windows: {
        Row: {
          created_at: string
          created_by: string | null
          ends_at: string
          id: string
          is_active: boolean
          message: string
          platforms: string[] | null
          starts_at: string
          title: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          created_by?: string | null
          ends_at: string
          id?: string
          is_active?: boolean
          message: string
          platforms?: string[] | null
          starts_at: string
          title: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          ends_at?: string
          id?: string
          is_active?: boolean
          message?: string
          platforms?: string[] | null
          starts_at?: string
          title?: string
        }
        Relationships: []
      }
      metadata_misses: {
        Row: {
          checked_at: string
          kind: string
          title_norm: string
          year: number
        }
        ComputedFields: never
        Insert: {
          checked_at?: string
          kind: string
          title_norm: string
          year?: number
        }
        Update: {
          checked_at?: string
          kind?: string
          title_norm?: string
          year?: number
        }
        Relationships: []
      }
      metadata_sync_state: {
        Row: {
          job: string
          last_error: string | null
          last_result: Json | null
          last_run_at: string | null
        }
        ComputedFields: never
        Insert: {
          job: string
          last_error?: string | null
          last_result?: Json | null
          last_run_at?: string | null
        }
        Update: {
          job?: string
          last_error?: string | null
          last_result?: Json | null
          last_run_at?: string | null
        }
        Relationships: []
      }
      movie_genres: {
        Row: {
          genre_id: number
          movie_id: string
        }
        ComputedFields: never
        Insert: {
          genre_id: number
          movie_id: string
        }
        Update: {
          genre_id?: number
          movie_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "movie_genres_genre_id_fkey"
            columns: ["genre_id"]
            isOneToOne: false
            referencedRelation: "genres"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "movie_genres_movie_id_fkey"
            columns: ["movie_id"]
            isOneToOne: false
            referencedRelation: "global_movies"
            referencedColumns: ["id"]
          },
        ]
      }
      notification_reads: {
        Row: {
          campaign_id: string
          read_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          campaign_id: string
          read_at?: string
          user_id: string
        }
        Update: {
          campaign_id?: string
          read_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "notification_reads_campaign_id_fkey"
            columns: ["campaign_id"]
            isOneToOne: false
            referencedRelation: "push_campaigns"
            referencedColumns: ["id"]
          },
        ]
      }
      onboarding_panel_types: {
        Row: {
          description: string | null
          fields: NonNullable<Json>
          help_text: string | null
          icon: string | null
          is_enabled: boolean
          key: string
          label: string
          platforms: string[] | null
          sort_order: number
          updated_at: string
          updated_by: string | null
        }
        ComputedFields: never
        Insert: {
          description?: string | null
          fields?: NonNullable<Json>
          help_text?: string | null
          icon?: string | null
          is_enabled?: boolean
          key: string
          label: string
          platforms?: string[] | null
          sort_order?: number
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          description?: string | null
          fields?: NonNullable<Json>
          help_text?: string | null
          icon?: string | null
          is_enabled?: boolean
          key?: string
          label?: string
          platforms?: string[] | null
          sort_order?: number
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: []
      }
      plans: {
        Row: {
          created_at: string
          description: string
          duration_days: number | null
          features: NonNullable<Json>
          id: string
          is_active: boolean
          is_default: boolean
          is_visible: boolean
          key: string
          max_devices: number
          max_panels: number
          max_profiles: number
          name: string
          price_label: string
          sort_order: number
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          description?: string
          duration_days?: number | null
          features?: NonNullable<Json>
          id?: string
          is_active?: boolean
          is_default?: boolean
          is_visible?: boolean
          key: string
          max_devices?: number
          max_panels?: number
          max_profiles?: number
          name: string
          price_label?: string
          sort_order?: number
          updated_at?: string
        }
        Update: {
          created_at?: string
          description?: string
          duration_days?: number | null
          features?: NonNullable<Json>
          id?: string
          is_active?: boolean
          is_default?: boolean
          is_visible?: boolean
          key?: string
          max_devices?: number
          max_panels?: number
          max_profiles?: number
          name?: string
          price_label?: string
          sort_order?: number
          updated_at?: string
        }
        Relationships: []
      }
      profiles: {
        Row: {
          avatar_url: string | null
          country: string | null
          created_at: string
          display_name: string | null
          id: string
          is_guest: boolean
          last_seen_at: string | null
          locale: string | null
          status: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          avatar_url?: string | null
          country?: string | null
          created_at?: string
          display_name?: string | null
          id: string
          is_guest?: boolean
          last_seen_at?: string | null
          locale?: string | null
          status?: string
          updated_at?: string
        }
        Update: {
          avatar_url?: string | null
          country?: string | null
          created_at?: string
          display_name?: string | null
          id?: string
          is_guest?: boolean
          last_seen_at?: string | null
          locale?: string | null
          status?: string
          updated_at?: string
        }
        Relationships: []
      }
      provider_health_daily: {
        Row: {
          day: string
          errors: number
          host: string
          ok: number
          rate_limited: number
          requests: number
          timeouts: number
        }
        ComputedFields: never
        Insert: {
          day: string
          errors?: number
          host: string
          ok?: number
          rate_limited?: number
          requests?: number
          timeouts?: number
        }
        Update: {
          day?: string
          errors?: number
          host?: string
          ok?: number
          rate_limited?: number
          requests?: number
          timeouts?: number
        }
        Relationships: []
      }
      push_campaigns: {
        Row: {
          audience: string
          body: string
          countries: string[] | null
          created_at: string
          created_by: string | null
          error: string | null
          failed_count: number
          finished_at: string | null
          id: string
          image_url: string | null
          link: string | null
          platforms: string[] | null
          removed_count: number
          send_at: string
          sent_count: number
          started_at: string | null
          status: string
          targeted: number
          title: string
          updated_at: string
          user_id: string | null
        }
        ComputedFields: never
        Insert: {
          audience?: string
          body: string
          countries?: string[] | null
          created_at?: string
          created_by?: string | null
          error?: string | null
          failed_count?: number
          finished_at?: string | null
          id?: string
          image_url?: string | null
          link?: string | null
          platforms?: string[] | null
          removed_count?: number
          send_at?: string
          sent_count?: number
          started_at?: string | null
          status?: string
          targeted?: number
          title: string
          updated_at?: string
          user_id?: string | null
        }
        Update: {
          audience?: string
          body?: string
          countries?: string[] | null
          created_at?: string
          created_by?: string | null
          error?: string | null
          failed_count?: number
          finished_at?: string | null
          id?: string
          image_url?: string | null
          link?: string | null
          platforms?: string[] | null
          removed_count?: number
          send_at?: string
          sent_count?: number
          started_at?: string | null
          status?: string
          targeted?: number
          title?: string
          updated_at?: string
          user_id?: string | null
        }
        Relationships: []
      }
      push_tokens: {
        Row: {
          app_version: string | null
          country: string | null
          created_at: string
          device_id: string
          last_seen_at: string
          locale: string | null
          platform: string
          token: string
          updated_at: string
          user_id: string | null
        }
        ComputedFields: never
        Insert: {
          app_version?: string | null
          country?: string | null
          created_at?: string
          device_id: string
          last_seen_at?: string
          locale?: string | null
          platform: string
          token: string
          updated_at?: string
          user_id?: string | null
        }
        Update: {
          app_version?: string | null
          country?: string | null
          created_at?: string
          device_id?: string
          last_seen_at?: string
          locale?: string | null
          platform?: string
          token?: string
          updated_at?: string
          user_id?: string | null
        }
        Relationships: []
      }
      rpc_hits: {
        Row: {
          bucket: string
          hit_key: string
          hits: number
          window_start: string
        }
        ComputedFields: never
        Insert: {
          bucket: string
          hit_key: string
          hits?: number
          window_start: string
        }
        Update: {
          bucket?: string
          hit_key?: string
          hits?: number
          window_start?: string
        }
        Relationships: []
      }
      series_genres: {
        Row: {
          genre_id: number
          series_id: string
        }
        ComputedFields: never
        Insert: {
          genre_id: number
          series_id: string
        }
        Update: {
          genre_id?: number
          series_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "series_genres_genre_id_fkey"
            columns: ["genre_id"]
            isOneToOne: false
            referencedRelation: "genres"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "series_genres_series_id_fkey"
            columns: ["series_id"]
            isOneToOne: false
            referencedRelation: "global_series"
            referencedColumns: ["id"]
          },
        ]
      }
      site_pages: {
        Row: {
          body: string
          created_at: string
          in_footer: boolean
          is_published: boolean
          seo_description: string | null
          seo_title: string | null
          slug: string
          sort_order: number
          title: string
          updated_at: string
          updated_by: string | null
        }
        ComputedFields: never
        Insert: {
          body?: string
          created_at?: string
          in_footer?: boolean
          is_published?: boolean
          seo_description?: string | null
          seo_title?: string | null
          slug: string
          sort_order?: number
          title: string
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          body?: string
          created_at?: string
          in_footer?: boolean
          is_published?: boolean
          seo_description?: string | null
          seo_title?: string | null
          slug?: string
          sort_order?: number
          title?: string
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: []
      }
      site_sections: {
        Row: {
          body: string | null
          created_at: string
          cta_href: string | null
          cta_label: string | null
          cta2_href: string | null
          cta2_label: string | null
          eyebrow: string | null
          id: string
          image_url: string | null
          is_enabled: boolean
          items: NonNullable<Json>
          kind: string
          page: string
          sort_order: number
          subtitle: string | null
          title: string | null
          updated_at: string
          updated_by: string | null
        }
        ComputedFields: never
        Insert: {
          body?: string | null
          created_at?: string
          cta_href?: string | null
          cta_label?: string | null
          cta2_href?: string | null
          cta2_label?: string | null
          eyebrow?: string | null
          id?: string
          image_url?: string | null
          is_enabled?: boolean
          items?: NonNullable<Json>
          kind: string
          page?: string
          sort_order?: number
          subtitle?: string | null
          title?: string | null
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          body?: string | null
          created_at?: string
          cta_href?: string | null
          cta_label?: string | null
          cta2_href?: string | null
          cta2_label?: string | null
          eyebrow?: string | null
          id?: string
          image_url?: string | null
          is_enabled?: boolean
          items?: NonNullable<Json>
          kind?: string
          page?: string
          sort_order?: number
          subtitle?: string | null
          title?: string | null
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: []
      }
      site_settings: {
        Row: {
          announcement: NonNullable<Json>
          coming_soon: NonNullable<Json>
          contact_email: string | null
          created_at: string
          downloader: NonNullable<Json>
          favicon_url: string | null
          footer: NonNullable<Json>
          id: number
          logo_url: string | null
          nav: NonNullable<Json>
          og_image_url: string | null
          seo: NonNullable<Json>
          site_name: string
          socials: NonNullable<Json>
          status: string
          tagline: string | null
          theme: NonNullable<Json>
          updated_at: string
          updated_by: string | null
        }
        ComputedFields: never
        Insert: {
          announcement?: NonNullable<Json>
          coming_soon?: NonNullable<Json>
          contact_email?: string | null
          created_at?: string
          downloader?: NonNullable<Json>
          favicon_url?: string | null
          footer?: NonNullable<Json>
          id?: number
          logo_url?: string | null
          nav?: NonNullable<Json>
          og_image_url?: string | null
          seo?: NonNullable<Json>
          site_name?: string
          socials?: NonNullable<Json>
          status?: string
          tagline?: string | null
          theme?: NonNullable<Json>
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          announcement?: NonNullable<Json>
          coming_soon?: NonNullable<Json>
          contact_email?: string | null
          created_at?: string
          downloader?: NonNullable<Json>
          favicon_url?: string | null
          footer?: NonNullable<Json>
          id?: number
          logo_url?: string | null
          nav?: NonNullable<Json>
          og_image_url?: string | null
          seo?: NonNullable<Json>
          site_name?: string
          socials?: NonNullable<Json>
          status?: string
          tagline?: string | null
          theme?: NonNullable<Json>
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: []
      }
      site_waitlist: {
        Row: {
          created_at: string
          email: string
          id: number
          source: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          email: string
          id?: never
          source?: string | null
          updated_at?: string
        }
        Update: {
          created_at?: string
          email?: string
          id?: never
          source?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      sports_competitions: {
        Row: {
          country: string | null
          created_at: string
          external_id: string | null
          external_source: string | null
          id: string
          is_enabled: boolean
          is_featured: boolean
          logo_url: string | null
          name: string
          season: string | null
          short_name: string | null
          sort_order: number
          sport: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          country?: string | null
          created_at?: string
          external_id?: string | null
          external_source?: string | null
          id?: string
          is_enabled?: boolean
          is_featured?: boolean
          logo_url?: string | null
          name: string
          season?: string | null
          short_name?: string | null
          sort_order?: number
          sport?: string
          updated_at?: string
        }
        Update: {
          country?: string | null
          created_at?: string
          external_id?: string | null
          external_source?: string | null
          id?: string
          is_enabled?: boolean
          is_featured?: boolean
          logo_url?: string | null
          name?: string
          season?: string | null
          short_name?: string | null
          sort_order?: number
          sport?: string
          updated_at?: string
        }
        Relationships: []
      }
      sports_events: {
        Row: {
          assist: string | null
          created_at: string
          detail: string | null
          extra_minute: number | null
          id: string
          match_id: string
          minute: number
          player: string | null
          team_id: string | null
          type: string
        }
        ComputedFields: never
        Insert: {
          assist?: string | null
          created_at?: string
          detail?: string | null
          extra_minute?: number | null
          id?: string
          match_id: string
          minute: number
          player?: string | null
          team_id?: string | null
          type: string
        }
        Update: {
          assist?: string | null
          created_at?: string
          detail?: string | null
          extra_minute?: number | null
          id?: string
          match_id?: string
          minute?: number
          player?: string | null
          team_id?: string | null
          type?: string
        }
        Relationships: [
          {
            foreignKeyName: "sports_events_match_id_fkey"
            columns: ["match_id"]
            isOneToOne: false
            referencedRelation: "sports_matches"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "sports_events_team_id_fkey"
            columns: ["team_id"]
            isOneToOne: false
            referencedRelation: "sports_teams"
            referencedColumns: ["id"]
          },
        ]
      }
      sports_lineups: {
        Row: {
          coach: string | null
          formation: string | null
          match_id: string
          players: NonNullable<Json>
          team_id: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          coach?: string | null
          formation?: string | null
          match_id: string
          players?: NonNullable<Json>
          team_id: string
          updated_at?: string
        }
        Update: {
          coach?: string | null
          formation?: string | null
          match_id?: string
          players?: NonNullable<Json>
          team_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "sports_lineups_match_id_fkey"
            columns: ["match_id"]
            isOneToOne: false
            referencedRelation: "sports_matches"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "sports_lineups_team_id_fkey"
            columns: ["team_id"]
            isOneToOne: false
            referencedRelation: "sports_teams"
            referencedColumns: ["id"]
          },
        ]
      }
      sports_match_channels: {
        Row: {
          channel_id: string | null
          channel_match: string | null
          country: string | null
          id: string
          match_id: string
          note: string | null
        }
        ComputedFields: never
        Insert: {
          channel_id?: string | null
          channel_match?: string | null
          country?: string | null
          id?: string
          match_id: string
          note?: string | null
        }
        Update: {
          channel_id?: string | null
          channel_match?: string | null
          country?: string | null
          id?: string
          match_id?: string
          note?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "sports_match_channels_channel_id_fkey"
            columns: ["channel_id"]
            isOneToOne: false
            referencedRelation: "global_channels"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "sports_match_channels_match_id_fkey"
            columns: ["match_id"]
            isOneToOne: false
            referencedRelation: "sports_matches"
            referencedColumns: ["id"]
          },
        ]
      }
      sports_matches: {
        Row: {
          away_score: number | null
          away_team_id: string
          competition_id: string | null
          created_at: string
          external_id: string | null
          external_source: string | null
          home_score: number | null
          home_team_id: string
          id: string
          is_featured: boolean
          is_hidden: boolean
          kickoff_at: string
          minute: number | null
          round: string | null
          sport: string
          status: string
          updated_at: string
          venue: string | null
        }
        ComputedFields: never
        Insert: {
          away_score?: number | null
          away_team_id: string
          competition_id?: string | null
          created_at?: string
          external_id?: string | null
          external_source?: string | null
          home_score?: number | null
          home_team_id: string
          id?: string
          is_featured?: boolean
          is_hidden?: boolean
          kickoff_at: string
          minute?: number | null
          round?: string | null
          sport?: string
          status?: string
          updated_at?: string
          venue?: string | null
        }
        Update: {
          away_score?: number | null
          away_team_id?: string
          competition_id?: string | null
          created_at?: string
          external_id?: string | null
          external_source?: string | null
          home_score?: number | null
          home_team_id?: string
          id?: string
          is_featured?: boolean
          is_hidden?: boolean
          kickoff_at?: string
          minute?: number | null
          round?: string | null
          sport?: string
          status?: string
          updated_at?: string
          venue?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "sports_matches_away_team_id_fkey"
            columns: ["away_team_id"]
            isOneToOne: false
            referencedRelation: "sports_teams"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "sports_matches_competition_id_fkey"
            columns: ["competition_id"]
            isOneToOne: false
            referencedRelation: "sports_competitions"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "sports_matches_home_team_id_fkey"
            columns: ["home_team_id"]
            isOneToOne: false
            referencedRelation: "sports_teams"
            referencedColumns: ["id"]
          },
        ]
      }
      sports_standings: {
        Row: {
          competition_id: string
          drawn: number
          form: string | null
          goals_against: number
          goals_for: number
          group_name: string
          lost: number
          played: number
          points: number
          rank: number
          team_id: string
          updated_at: string
          won: number
        }
        ComputedFields: never
        Insert: {
          competition_id: string
          drawn?: number
          form?: string | null
          goals_against?: number
          goals_for?: number
          group_name?: string
          lost?: number
          played?: number
          points?: number
          rank: number
          team_id: string
          updated_at?: string
          won?: number
        }
        Update: {
          competition_id?: string
          drawn?: number
          form?: string | null
          goals_against?: number
          goals_for?: number
          group_name?: string
          lost?: number
          played?: number
          points?: number
          rank?: number
          team_id?: string
          updated_at?: string
          won?: number
        }
        Relationships: [
          {
            foreignKeyName: "sports_standings_competition_id_fkey"
            columns: ["competition_id"]
            isOneToOne: false
            referencedRelation: "sports_competitions"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "sports_standings_team_id_fkey"
            columns: ["team_id"]
            isOneToOne: false
            referencedRelation: "sports_teams"
            referencedColumns: ["id"]
          },
        ]
      }
      sports_sync_state: {
        Row: {
          cursor: NonNullable<Json>
          last_error: string | null
          last_synced_at: string | null
          resource: string
          source: string
        }
        ComputedFields: never
        Insert: {
          cursor?: NonNullable<Json>
          last_error?: string | null
          last_synced_at?: string | null
          resource: string
          source: string
        }
        Update: {
          cursor?: NonNullable<Json>
          last_error?: string | null
          last_synced_at?: string | null
          resource?: string
          source?: string
        }
        Relationships: []
      }
      sports_teams: {
        Row: {
          country: string | null
          created_at: string
          external_id: string | null
          external_source: string | null
          id: string
          logo_url: string | null
          name: string
          short_name: string | null
          sport: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          country?: string | null
          created_at?: string
          external_id?: string | null
          external_source?: string | null
          id?: string
          logo_url?: string | null
          name: string
          short_name?: string | null
          sport?: string
          updated_at?: string
        }
        Update: {
          country?: string | null
          created_at?: string
          external_id?: string | null
          external_source?: string | null
          id?: string
          logo_url?: string | null
          name?: string
          short_name?: string | null
          sport?: string
          updated_at?: string
        }
        Relationships: []
      }
      support_replies: {
        Row: {
          admin_id: string | null
          body: string
          created_at: string
          id: string
          ticket_id: string
        }
        ComputedFields: never
        Insert: {
          admin_id?: string | null
          body: string
          created_at?: string
          id?: string
          ticket_id: string
        }
        Update: {
          admin_id?: string | null
          body?: string
          created_at?: string
          id?: string
          ticket_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "support_replies_ticket_id_fkey"
            columns: ["ticket_id"]
            isOneToOne: false
            referencedRelation: "support_tickets"
            referencedColumns: ["id"]
          },
        ]
      }
      support_tickets: {
        Row: {
          app_version: string | null
          contact: string
          created_at: string
          device_id: string | null
          device_model: string | null
          id: string
          item_id: string | null
          item_kind: string | null
          item_title: string | null
          kind: string
          language: string | null
          log_lines: NonNullable<Json>
          message: string
          panel_type: string | null
          platform: string | null
          status: string
          updated_at: string
          user_id: string | null
        }
        ComputedFields: never
        Insert: {
          app_version?: string | null
          contact: string
          created_at?: string
          device_id?: string | null
          device_model?: string | null
          id?: string
          item_id?: string | null
          item_kind?: string | null
          item_title?: string | null
          kind?: string
          language?: string | null
          log_lines?: NonNullable<Json>
          message: string
          panel_type?: string | null
          platform?: string | null
          status?: string
          updated_at?: string
          user_id?: string | null
        }
        Update: {
          app_version?: string | null
          contact?: string
          created_at?: string
          device_id?: string | null
          device_model?: string | null
          id?: string
          item_id?: string | null
          item_kind?: string | null
          item_title?: string | null
          kind?: string
          language?: string | null
          log_lines?: NonNullable<Json>
          message?: string
          panel_type?: string | null
          platform?: string | null
          status?: string
          updated_at?: string
          user_id?: string | null
        }
        Relationships: []
      }
      top10_items: {
        Row: {
          image_url: string | null
          item_kind: string
          list_id: string
          match_title: string | null
          panel_item_id: string | null
          panel_key: string | null
          rank: number
          title: string | null
          tmdb_id: number | null
        }
        ComputedFields: never
        Insert: {
          image_url?: string | null
          item_kind: string
          list_id: string
          match_title?: string | null
          panel_item_id?: string | null
          panel_key?: string | null
          rank: number
          title?: string | null
          tmdb_id?: number | null
        }
        Update: {
          image_url?: string | null
          item_kind?: string
          list_id?: string
          match_title?: string | null
          panel_item_id?: string | null
          panel_key?: string | null
          rank?: number
          title?: string | null
          tmdb_id?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "top10_items_list_id_fkey"
            columns: ["list_id"]
            isOneToOne: false
            referencedRelation: "top10_lists"
            referencedColumns: ["id"]
          },
        ]
      }
      top10_lists: {
        Row: {
          content_kind: string
          country: string | null
          created_at: string
          id: string
          is_enabled: boolean
          params: NonNullable<Json>
          source: string
          title: string
          updated_at: string
          updated_by: string | null
        }
        ComputedFields: never
        Insert: {
          content_kind: string
          country?: string | null
          created_at?: string
          id?: string
          is_enabled?: boolean
          params?: NonNullable<Json>
          source?: string
          title: string
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          content_kind?: string
          country?: string | null
          created_at?: string
          id?: string
          is_enabled?: boolean
          params?: NonNullable<Json>
          source?: string
          title?: string
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: []
      }
      user_devices: {
        Row: {
          app_version: string | null
          created_at: string
          device_id: string
          first_seen_at: string
          last_seen_at: string
          model: string | null
          name: string | null
          os_version: string | null
          panel_kind: string | null
          platform: string
          revoked_at: string | null
          revoked_by: string | null
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          app_version?: string | null
          created_at?: string
          device_id: string
          first_seen_at?: string
          last_seen_at?: string
          model?: string | null
          name?: string | null
          os_version?: string | null
          panel_kind?: string | null
          platform?: string
          revoked_at?: string | null
          revoked_by?: string | null
          updated_at?: string
          user_id: string
        }
        Update: {
          app_version?: string | null
          created_at?: string
          device_id?: string
          first_seen_at?: string
          last_seen_at?: string
          model?: string | null
          name?: string | null
          os_version?: string | null
          panel_kind?: string | null
          platform?: string
          revoked_at?: string | null
          revoked_by?: string | null
          updated_at?: string
          user_id?: string
        }
        Relationships: []
      }
      user_entitlements: {
        Row: {
          created_at: string
          ends_at: string | null
          granted_by: string | null
          note: string | null
          plan_id: string
          starts_at: string
          status: string
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          ends_at?: string | null
          granted_by?: string | null
          note?: string | null
          plan_id: string
          starts_at?: string
          status?: string
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          ends_at?: string | null
          granted_by?: string | null
          note?: string | null
          plan_id?: string
          starts_at?: string
          status?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "user_entitlements_plan_id_fkey"
            columns: ["plan_id"]
            isOneToOne: false
            referencedRelation: "plans"
            referencedColumns: ["id"]
          },
        ]
      }
      user_library: {
        Row: {
          changed_at: string
          created_at: string
          duration_sec: number | null
          extra: NonNullable<Json>
          in_my_list: boolean
          item_id: string
          kind: string
          panel_key: string
          position_sec: number | null
          poster_url: string | null
          profile_key: string
          progress: number
          rating: number
          series_id: string | null
          title: string
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          changed_at: string
          created_at?: string
          duration_sec?: number | null
          extra?: NonNullable<Json>
          in_my_list?: boolean
          item_id: string
          kind: string
          panel_key: string
          position_sec?: number | null
          poster_url?: string | null
          profile_key?: string
          progress?: number
          rating?: number
          series_id?: string | null
          title?: string
          updated_at?: string
          user_id: string
        }
        Update: {
          changed_at?: string
          created_at?: string
          duration_sec?: number | null
          extra?: NonNullable<Json>
          in_my_list?: boolean
          item_id?: string
          kind?: string
          panel_key?: string
          position_sec?: number | null
          poster_url?: string | null
          profile_key?: string
          progress?: number
          rating?: number
          series_id?: string | null
          title?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: []
      }
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      _analytics_clean_title: { Args: { p_title: string }; Returns: string }
      _analytics_maintenance: {
        Args: Record<PropertyKey, never>
        Returns: undefined
      }
      _analytics_title_key: {
        Args: {
          p_item: string
          p_kind: string
          p_title: string
          p_tmdb: number
        }
        Returns: string
      }
      _apply_coupon_grant: {
        Args: { p_days: number; p_note: string; p_plan: string; p_user: string }
        Returns: undefined
      }
      _clean_plan_features: { Args: { p: Json }; Returns: Json }
      _coupons_flag_on: { Args: Record<PropertyKey, never>; Returns: boolean }
      _entitlement_json: { Args: { p_user: string }; Returns: Json }
      _inbox_matches: {
        Args: {
          c: Omit<
            Database["public"]["Tables"]["push_campaigns"]["Row"],
            Database["public"]["Tables"]["push_campaigns"]["ComputedFields"]
          >
          p_country: string
          p_platform: string
          p_user: string
        }
        Returns: boolean
      }
      _library_profile_ok: { Args: { p_profile: string }; Returns: boolean }
      _live_send: {
        Args: {
          p_event: string
          p_payload: Json
          p_private: boolean
          p_topic: string
        }
        Returns: undefined
      }
      _max_profiles: { Args: Record<PropertyKey, never>; Returns: number }
      _new_coupon_code: { Args: Record<PropertyKey, never>; Returns: string }
      _normalize_coupon_code: { Args: { p: string }; Returns: string }
      _other_active_super_admins: { Args: { p_user: string }; Returns: number }
      _pin_failed: { Args: { uid: string }; Returns: undefined }
      _plan_for: {
        Args: { p_user: string }
        Returns: {
          created_at: string
          description: string
          duration_days: number | null
          features: NonNullable<Json>
          id: string
          is_active: boolean
          is_default: boolean
          is_visible: boolean
          key: string
          max_devices: number
          max_panels: number
          max_profiles: number
          name: string
          price_label: string
          sort_order: number
          updated_at: string
        }
        SetofOptions: {
          from: "*"
          to: "plans"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      _profile_json: {
        Args: {
          p: Omit<
            Database["public"]["Tables"]["account_profiles"]["Row"],
            Database["public"]["Tables"]["account_profiles"]["ComputedFields"]
          >
        }
        Returns: Json
      }
      _provider_health_maintenance: {
        Args: Record<PropertyKey, never>
        Returns: undefined
      }
      _provider_health_rollup: { Args: { p_day: string }; Returns: undefined }
      _provider_host_from_log: { Args: { p_message: string }; Returns: string }
      _provider_log_kind: { Args: { p_message: string }; Returns: string }
      _push_cleanup: { Args: Record<PropertyKey, never>; Returns: undefined }
      _push_cron_tick: { Args: Record<PropertyKey, never>; Returns: undefined }
      _push_matches: {
        Args: {
          p_audience: string
          p_countries: string[]
          p_platforms: string[]
          p_user: string
          t: Omit<
            Database["public"]["Tables"]["push_tokens"]["Row"],
            Database["public"]["Tables"]["push_tokens"]["ComputedFields"]
          >
        }
        Returns: boolean
      }
      _push_user_by_email: { Args: { p_email: string }; Returns: string }
      _rpc_rate_ok: {
        Args: {
          p_bucket: string
          p_key: string
          p_max: number
          p_window: string
        }
        Returns: boolean
      }
      _support_clean_text: {
        Args: { p_max: number; p_text: string }
        Returns: string
      }
      account_export: { Args: Record<PropertyKey, never>; Returns: Json }
      admin_analytics_overview: { Args: { p_days?: number }; Returns: Json }
      admin_audit_entities: {
        Args: Record<PropertyKey, never>
        Returns: string[]
      }
      admin_audit_logs: {
        Args: {
          p_action?: string
          p_entity?: string
          p_limit?: number
          p_offset?: number
          p_q?: string
          p_since?: string
        }
        Returns: {
          action: string
          actor_email: string
          actor_id: string
          after: Json
          before: Json
          created_at: string
          entity: string
          entity_id: string
          id: number
          meta: Json
        }[]
      }
      admin_config_history: {
        Args: { p_limit?: number }
        Returns: {
          notes: string
          published_at: string
          published_by: string
          restored_from: number
          size_bytes: number
          version: number
        }[]
      }
      admin_config_status: { Args: Record<PropertyKey, never>; Returns: Json }
      admin_dashboard_stats: { Args: Record<PropertyKey, never>; Returns: Json }
      admin_device_counts: {
        Args: Record<PropertyKey, never>
        Returns: {
          active_7_days: number
          revoked: number
          total: number
        }[]
      }
      admin_entitlement_counts: {
        Args: Record<PropertyKey, never>
        Returns: {
          active: number
          expired: number
          grants: number
          plans: number
        }[]
      }
      admin_extend_entitlement: {
        Args: { p_days: number; p_note?: string; p_user: string }
        Returns: undefined
      }
      admin_find_user: { Args: { p_email: string }; Returns: string }
      admin_flag_overrides: {
        Args: Record<PropertyKey, never>
        Returns: {
          enabled: boolean
          ends_at: string
          flag_key: string
          id: string
          starts_at: string
          target_label: string
          target_type: string
          target_value: string
        }[]
      }
      admin_get_coupon_settings: {
        Args: Record<PropertyKey, never>
        Returns: {
          id: number
          referral_days: number
          referral_max_redemptions: number | null
          referral_plan_id: string | null
          referral_reward_days: number
          referrals_enabled: boolean
          updated_at: string
        }
        SetofOptions: {
          from: "*"
          to: "coupon_settings"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      admin_grant_entitlement: {
        Args: {
          p_days?: number
          p_email: string
          p_note?: string
          p_plan: string
        }
        Returns: undefined
      }
      admin_health_overview: { Args: Record<PropertyKey, never>; Returns: Json }
      admin_list_admins: {
        Args: Record<PropertyKey, never>
        Returns: {
          added_at: string
          email: string
          is_active: boolean
          last_sign_in_at: string
          role_key: string
          role_name: string
          user_id: string
        }[]
      }
      admin_list_coupon_redemptions: {
        Args: { p_coupon?: string; p_limit?: number }
        Returns: {
          code: string
          coupon_id: string
          created_at: string
          days: number
          email: string
          id: string
          plan_name: string
        }[]
      }
      admin_list_coupons: {
        Args: { p_before?: string; p_limit?: number; p_search?: string }
        Returns: {
          code: string
          created_at: string
          duration_days: number
          ends_at: string
          id: string
          is_active: boolean
          kind: string
          max_per_user: number
          max_redemptions: number
          note: string
          owner_email: string
          plan_id: string
          plan_key: string
          plan_name: string
          redeemed_count: number
          reward_days: number
          starts_at: string
        }[]
      }
      admin_list_devices: {
        Args: { p_before_seen?: string; p_limit?: number; p_search?: string }
        Returns: {
          app_version: string
          device_id: string
          email: string
          first_seen_at: string
          last_seen_at: string
          model: string
          name: string
          panel_kind: string
          platform: string
          revoked_at: string
          user_id: string
        }[]
      }
      admin_list_entitlements: {
        Args: { p_before?: string; p_limit?: number; p_search?: string }
        Returns: {
          email: string
          ends_at: string
          note: string
          plan_id: string
          plan_key: string
          plan_name: string
          starts_at: string
          status: string
          updated_at: string
          user_id: string
        }[]
      }
      admin_list_plan_keys: {
        Args: Record<PropertyKey, never>
        Returns: {
          key: string
          name: string
        }[]
      }
      admin_list_plans: {
        Args: Record<PropertyKey, never>
        Returns: {
          created_at: string
          description: string
          duration_days: number | null
          features: NonNullable<Json>
          id: string
          is_active: boolean
          is_default: boolean
          is_visible: boolean
          key: string
          max_devices: number
          max_panels: number
          max_profiles: number
          name: string
          price_label: string
          sort_order: number
          updated_at: string
        }[]
        SetofOptions: {
          from: "*"
          to: "plans"
          isOneToOne: false
          isSetofReturn: true
        }
      }
      admin_list_support_tickets: {
        Args: {
          p_before?: string
          p_limit?: number
          p_search?: string
          p_status?: string
        }
        Returns: Json
      }
      admin_list_users: {
        Args: {
          p_before_created?: string
          p_before_id?: string
          p_limit?: number
          p_search?: string
          p_status?: string
        }
        Returns: {
          created_at: string
          display_name: string
          email: string
          email_confirmed: boolean
          id: string
          is_admin: boolean
          last_seen_at: string
          last_sign_in_at: string
          library_titles: number
          profile_count: number
          status: string
          watching: number
        }[]
      }
      admin_provider_health: { Args: { p_days?: number }; Returns: Json }
      admin_push_cancel: { Args: { p_id: string }; Returns: undefined }
      admin_push_create: {
        Args: {
          p_audience?: string
          p_body: string
          p_countries?: string[]
          p_image_url?: string
          p_link?: string
          p_platforms?: string[]
          p_send_at?: string
          p_title: string
          p_user_email?: string
        }
        Returns: string
      }
      admin_push_estimate: {
        Args: {
          p_audience?: string
          p_countries?: string[]
          p_platforms?: string[]
          p_user_email?: string
        }
        Returns: number
      }
      admin_remove: { Args: { p_user: string }; Returns: undefined }
      admin_reply_support_ticket: {
        Args: { p_body: string; p_id: string }
        Returns: string
      }
      admin_republish_version: {
        Args: { p_notes?: string; p_version: number }
        Returns: number
      }
      admin_revoke_device: {
        Args: { p_device: string; p_reason?: string; p_user: string }
        Returns: undefined
      }
      admin_revoke_entitlement: {
        Args: { p_note?: string; p_user: string }
        Returns: undefined
      }
      admin_save_coupon: {
        Args: {
          p_code: string
          p_duration_days: number
          p_ends_at: string
          p_id: string
          p_is_active: boolean
          p_kind: string
          p_max_per_user: number
          p_max_redemptions: number
          p_note: string
          p_owner_email: string
          p_plan: string
          p_reward_days: number
          p_starts_at: string
        }
        Returns: string
      }
      admin_save_coupon_settings: {
        Args: {
          p_referral_days: number
          p_referral_max_redemptions: number
          p_referral_plan: string
          p_referral_reward_days: number
          p_referrals_enabled: boolean
        }
        Returns: undefined
      }
      admin_save_plan: {
        Args: {
          p_description: string
          p_duration_days: number
          p_features: Json
          p_id: string
          p_is_active: boolean
          p_is_default: boolean
          p_is_visible: boolean
          p_key: string
          p_max_devices: number
          p_max_panels: number
          p_max_profiles: number
          p_name: string
          p_price_label: string
          p_sort_order: number
        }
        Returns: string
      }
      admin_security_state: { Args: Record<PropertyKey, never>; Returns: Json }
      admin_session: { Args: Record<PropertyKey, never>; Returns: Json }
      admin_set_active: {
        Args: { p_active: boolean; p_user: string }
        Returns: undefined
      }
      admin_set_coupon_active: {
        Args: { p_active: boolean; p_id: string }
        Returns: undefined
      }
      admin_set_role: {
        Args: { p_role_key: string; p_user: string }
        Returns: undefined
      }
      admin_set_support_status: {
        Args: { p_id: string; p_status: string }
        Returns: undefined
      }
      admin_set_user_status: {
        Args: { p_reason?: string; p_status: string; p_user: string }
        Returns: undefined
      }
      admin_user_counts: {
        Args: Record<PropertyKey, never>
        Returns: {
          active: number
          banned: number
          last_7_days: number
          suspended: number
          total: number
        }[]
      }
      admin_user_id_by_email: { Args: { p_email: string }; Returns: string }
      bootstrap_super_admin: { Args: { p_email: string }; Returns: string }
      build_app_config_snapshot: {
        Args: Record<PropertyKey, never>
        Returns: Json
      }
      build_home_snapshot: { Args: Record<PropertyKey, never>; Returns: Json }
      config_item_visible: {
        Args: {
          p_country: string
          p_now: string
          p_platform: string
          p_signed_in: boolean
          x: Json
        }
        Returns: boolean
      }
      device_checkin: {
        Args: { p_device: Json; p_signed_in?: boolean }
        Returns: Json
      }
      device_rename_mine: {
        Args: { p_device: string; p_name: string }
        Returns: undefined
      }
      device_revoke_mine: { Args: { p_device: string }; Returns: undefined }
      device_revoke_others_mine: { Args: { p_keep: string }; Returns: number }
      get_ads: {
        Args: { p_country?: string; p_platform: string }
        Returns: Json
      }
      get_app_config: {
        Args: {
          p_app_version?: string
          p_country?: string
          p_known_version?: number
          p_platform: string
        }
        Returns: Json
      }
      get_match: { Args: { p_id: string }; Returns: Json }
      get_matches: {
        Args: {
          p_competition?: string
          p_featured_only?: boolean
          p_limit?: number
          p_window?: string
        }
        Returns: Json
      }
      get_matches_between: {
        Args: { p_from: string; p_limit?: number; p_to: string }
        Returns: Json
      }
      get_my_entitlements: { Args: Record<PropertyKey, never>; Returns: Json }
      get_my_notifications: {
        Args: { p_country?: string; p_limit?: number; p_platform?: string }
        Returns: Json
      }
      get_my_referral_code: { Args: Record<PropertyKey, never>; Returns: Json }
      get_standings: { Args: { p_competition: string }; Returns: Json }
      get_watch_stats: {
        Args: { p_days?: number; p_kind?: string; p_limit?: number }
        Returns: Json
      }
      has_permission: { Args: { perm: string }; Returns: boolean }
      is_admin: { Args: Record<PropertyKey, never>; Returns: boolean }
      join_waitlist: {
        Args: { p_email: string; p_source?: string }
        Returns: boolean
      }
      library_pull: {
        Args: { p_panel: string; p_profile?: string; p_since?: string }
        Returns: Json
      }
      library_push: {
        Args: { p_items: Json; p_panel: string; p_profile?: string }
        Returns: number
      }
      log_app_events: {
        Args: {
          p_device: string
          p_events: Json
          p_model: string
          p_platform: string
          p_session: string
          p_version: string
        }
        Returns: number
      }
      log_audit: {
        Args: {
          p_action: string
          p_after?: Json
          p_before?: Json
          p_entity: string
          p_entity_id?: string
          p_meta?: Json
        }
        Returns: number
      }
      mark_all_notifications_read: {
        Args: { p_country?: string; p_platform?: string }
        Returns: number
      }
      mark_notification_read: { Args: { p_id: string }; Returns: number }
      my_permissions: { Args: Record<PropertyKey, never>; Returns: string[] }
      parental_pin_set: {
        Args: { p_password: string; p_pin: string }
        Returns: string
      }
      parental_pin_status: {
        Args: Record<PropertyKey, never>
        Returns: boolean
      }
      parental_pin_verify: { Args: { p_pin: string }; Returns: string }
      profile_create: {
        Args: { p_kids?: boolean; p_name: string }
        Returns: Json
      }
      profile_delete: { Args: { p_id: string }; Returns: undefined }
      profile_update: {
        Args: {
          p_avatar?: string
          p_clear_avatar?: boolean
          p_id: string
          p_kids?: boolean
          p_locked?: boolean
          p_name?: string
        }
        Returns: Json
      }
      profiles_list: { Args: Record<PropertyKey, never>; Returns: Json }
      publish_app_config: { Args: { p_notes?: string }; Returns: number }
      push_claim: {
        Args: { p_id?: string }
        Returns: {
          audience: string
          body: string
          countries: string[] | null
          created_at: string
          created_by: string | null
          error: string | null
          failed_count: number
          finished_at: string | null
          id: string
          image_url: string | null
          link: string | null
          platforms: string[] | null
          removed_count: number
          send_at: string
          sent_count: number
          started_at: string | null
          status: string
          targeted: number
          title: string
          updated_at: string
          user_id: string | null
        }[]
        SetofOptions: {
          from: "*"
          to: "push_campaigns"
          isOneToOne: false
          isSetofReturn: true
        }
      }
      push_finish: {
        Args: {
          p_campaign: string
          p_dead_tokens: string[]
          p_error?: string
          p_failed: number
          p_sent: number
          p_targeted: number
        }
        Returns: undefined
      }
      push_register: {
        Args: {
          p_app?: string
          p_country?: string
          p_device: string
          p_locale?: string
          p_platform: string
          p_token: string
        }
        Returns: undefined
      }
      push_targets: {
        Args: { p_after?: string; p_campaign: string; p_limit?: number }
        Returns: {
          device_id: string
          platform: string
          token: string
        }[]
      }
      push_unregister: { Args: { p_device: string }; Returns: undefined }
      record_analytics_events: {
        Args: {
          p_device: string
          p_events: Json
          p_platform: string
          p_version: string
        }
        Returns: number
      }
      redeem_coupon: { Args: { p_code: string }; Returns: Json }
      search_catalog: {
        Args: { kinds?: string[]; max_results?: number; q: string }
        Returns: {
          id: string
          image: string
          kind: string
          score: number
          title: string
          year: number
        }[]
      }
      submit_support_ticket: {
        Args: {
          p_contact: string
          p_device?: string
          p_item_id?: string
          p_item_kind?: string
          p_item_title?: string
          p_kind?: string
          p_language?: string
          p_logs?: Json
          p_message: string
          p_model?: string
          p_panel?: string
          p_platform?: string
          p_version?: string
        }
        Returns: string
      }
      version_cmp: { Args: { a: string; b: string }; Returns: number }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  public: {
    Enums: {},
  },
} as const
