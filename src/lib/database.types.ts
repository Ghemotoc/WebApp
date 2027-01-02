export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[];

export type Database = {
  public: {
    Tables: {
      about_page_numbers_kept: {
        Row: {
          classic_authors: number;
          classic_works: number;
          counted_at: string;
          countries: NonNullable<Json>;
          is_only_line: boolean;
          languages: number;
          member_works: number;
          members: number;
        };
        ComputedFields: never;
        Insert: {
          classic_authors: number;
          classic_works: number;
          counted_at?: string;
          countries: NonNullable<Json>;
          is_only_line?: boolean;
          languages: number;
          member_works: number;
          members: number;
        };
        Update: {
          classic_authors?: number;
          classic_works?: number;
          counted_at?: string;
          countries?: NonNullable<Json>;
          is_only_line?: boolean;
          languages?: number;
          member_works?: number;
          members?: number;
        };
        Relationships: [];
      };
      abuse_image_addresses: {
        Row: {
          created_at: string;
          evidence_id: string;
          session_ip: unknown;
          session_ip_at: string | null;
          sign_up_ip_period: string | null;
          sign_up_ip_scrambled: string | null;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          evidence_id: string;
          session_ip?: unknown;
          session_ip_at?: string | null;
          sign_up_ip_period?: string | null;
          sign_up_ip_scrambled?: string | null;
          user_id: string;
        };
        Update: {
          created_at?: string;
          evidence_id?: string;
          session_ip?: unknown;
          session_ip_at?: string | null;
          sign_up_ip_period?: string | null;
          sign_up_ip_scrambled?: string | null;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'abuse_image_addresses_evidence_id_fkey';
            columns: ['evidence_id'];
            isOneToOne: true;
            referencedRelation: 'abuse_image_evidence';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'abuse_image_addresses_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      abuse_image_evidence: {
        Row: {
          case_id: string | null;
          case_reference: string;
          created_at: string;
          described_by_user_id: string | null;
          description: string;
          file_sha256: string | null;
          id: string;
          keep_until: string;
          legal_hold: boolean;
          legal_hold_reason: string | null;
          picture_id: string | null;
          picture_kind: Database['public']['Enums']['picture_kind'];
          police_request_name: string | null;
          police_request_reference: string | null;
          police_requested_on: string | null;
          reported_at: string;
          reversal_outcome: string | null;
          reversed_at: string | null;
          source: string;
          updated_at: string;
          uploaded_at: string;
          uploader_ip_period: string | null;
          uploader_ip_scrambled: string | null;
          user_id: string;
          abuse_image_addresses_held: boolean | null;
        };
        ComputedFields: 'abuse_image_addresses_held';
        Insert: {
          case_id?: string | null;
          case_reference: string;
          created_at?: string;
          described_by_user_id?: string | null;
          description: string;
          file_sha256?: string | null;
          id?: string;
          keep_until: string;
          legal_hold?: boolean;
          legal_hold_reason?: string | null;
          picture_id?: string | null;
          picture_kind: Database['public']['Enums']['picture_kind'];
          police_request_name?: string | null;
          police_request_reference?: string | null;
          police_requested_on?: string | null;
          reported_at?: string;
          reversal_outcome?: string | null;
          reversed_at?: string | null;
          source: string;
          updated_at?: string;
          uploaded_at: string;
          uploader_ip_period?: string | null;
          uploader_ip_scrambled?: string | null;
          user_id: string;
        };
        Update: {
          case_id?: string | null;
          case_reference?: string;
          created_at?: string;
          described_by_user_id?: string | null;
          description?: string;
          file_sha256?: string | null;
          id?: string;
          keep_until?: string;
          legal_hold?: boolean;
          legal_hold_reason?: string | null;
          picture_id?: string | null;
          picture_kind?: Database['public']['Enums']['picture_kind'];
          police_request_name?: string | null;
          police_request_reference?: string | null;
          police_requested_on?: string | null;
          reported_at?: string;
          reversal_outcome?: string | null;
          reversed_at?: string | null;
          source?: string;
          updated_at?: string;
          uploaded_at?: string;
          uploader_ip_period?: string | null;
          uploader_ip_scrambled?: string | null;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'abuse_image_evidence_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'abuse_image_evidence_described_by_user_id_fkey';
            columns: ['described_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'abuse_image_evidence_picture_id_fkey';
            columns: ['picture_id'];
            isOneToOne: false;
            referencedRelation: 'picture_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'abuse_image_evidence_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      abuse_image_notices: {
        Row: {
          account_message: string | null;
          case_id: string;
          created_at: string;
          due_at: string;
          id: string;
          picture_message: string | null;
          police_hold_name: string | null;
          police_hold_reference: string | null;
          police_hold_until: string | null;
          sent_at: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          account_message?: string | null;
          case_id: string;
          created_at?: string;
          due_at?: string;
          id?: string;
          picture_message?: string | null;
          police_hold_name?: string | null;
          police_hold_reference?: string | null;
          police_hold_until?: string | null;
          sent_at?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          account_message?: string | null;
          case_id?: string;
          created_at?: string;
          due_at?: string;
          id?: string;
          picture_message?: string | null;
          police_hold_name?: string | null;
          police_hold_reference?: string | null;
          police_hold_until?: string | null;
          sent_at?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'abuse_image_notices_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: true;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'abuse_image_notices_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      abuse_image_reversals: {
        Row: {
          account_opened: boolean | null;
          asked_at: string;
          asked_by_user_id: string;
          case_id: string;
          confirmed_alone: boolean;
          confirmed_at: string | null;
          confirmed_by_user_id: string | null;
          created_at: string;
          id: string;
          outcome: string;
          picture_returned: boolean;
          police_to_tell: boolean;
          police_told_by_user_id: string | null;
          police_told_on: string | null;
          police_wait_name: string | null;
          police_wait_reference: string | null;
          police_wait_until: string | null;
          reason: string;
          updated_at: string;
          user_id: string;
          abuse_image_reversal_text: string | null;
          tell_member_about_reversal: undefined | null;
        };
        ComputedFields: 'abuse_image_reversal_text' | 'tell_member_about_reversal';
        Insert: {
          account_opened?: boolean | null;
          asked_at?: string;
          asked_by_user_id: string;
          case_id: string;
          confirmed_alone?: boolean;
          confirmed_at?: string | null;
          confirmed_by_user_id?: string | null;
          created_at?: string;
          id?: string;
          outcome: string;
          picture_returned?: boolean;
          police_to_tell?: boolean;
          police_told_by_user_id?: string | null;
          police_told_on?: string | null;
          police_wait_name?: string | null;
          police_wait_reference?: string | null;
          police_wait_until?: string | null;
          reason: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          account_opened?: boolean | null;
          asked_at?: string;
          asked_by_user_id?: string;
          case_id?: string;
          confirmed_alone?: boolean;
          confirmed_at?: string | null;
          confirmed_by_user_id?: string | null;
          created_at?: string;
          id?: string;
          outcome?: string;
          picture_returned?: boolean;
          police_to_tell?: boolean;
          police_told_by_user_id?: string | null;
          police_told_on?: string | null;
          police_wait_name?: string | null;
          police_wait_reference?: string | null;
          police_wait_until?: string | null;
          reason?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'abuse_image_reversals_asked_by_user_id_fkey';
            columns: ['asked_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'abuse_image_reversals_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: true;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'abuse_image_reversals_confirmed_by_user_id_fkey';
            columns: ['confirmed_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'abuse_image_reversals_police_told_by_user_id_fkey';
            columns: ['police_told_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'abuse_image_reversals_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      account_deletions: {
        Row: {
          cancelled_at: string | null;
          completed_at: string | null;
          content_deleted_at: string | null;
          created_at: string;
          data_request_id: string | null;
          delete_after: string;
          id: string;
          is_immediate: boolean;
          letter_queued_at: string | null;
          reason: string;
          requested_at: string;
          updated_at: string;
          user_id: string;
          restore_closing_account: undefined | null;
        };
        ComputedFields: 'restore_closing_account';
        Insert: {
          cancelled_at?: string | null;
          completed_at?: string | null;
          content_deleted_at?: string | null;
          created_at?: string;
          data_request_id?: string | null;
          delete_after: string;
          id?: string;
          is_immediate?: boolean;
          letter_queued_at?: string | null;
          reason?: string;
          requested_at?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          cancelled_at?: string | null;
          completed_at?: string | null;
          content_deleted_at?: string | null;
          created_at?: string;
          data_request_id?: string | null;
          delete_after?: string;
          id?: string;
          is_immediate?: boolean;
          letter_queued_at?: string | null;
          reason?: string;
          requested_at?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'account_deletions_data_request_id_fkey';
            columns: ['data_request_id'];
            isOneToOne: false;
            referencedRelation: 'data_requests';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'account_deletions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      account_last_used: {
        Row: {
          closing_notice_at: string | null;
          created_at: string;
          notices_for: string | null;
          nudges_sent: number;
          updated_at: string;
          used_on: string | null;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          closing_notice_at?: string | null;
          created_at?: string;
          notices_for?: string | null;
          nudges_sent?: number;
          updated_at?: string;
          used_on?: string | null;
          user_id: string;
        };
        Update: {
          closing_notice_at?: string | null;
          created_at?: string;
          notices_for?: string | null;
          nudges_sent?: number;
          updated_at?: string;
          used_on?: string | null;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'account_last_used_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      account_staff_notes: {
        Row: {
          author_user_id: string;
          body: string;
          created_at: string;
          id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          author_user_id: string;
          body: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          author_user_id?: string;
          body?: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'account_staff_notes_author_user_id_fkey';
            columns: ['author_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'account_staff_notes_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      ad_blocked_categories: {
        Row: {
          category_key: string;
          created_at: string;
          id: string;
          is_fixed: boolean;
          label_en: string;
          label_ro: string;
          updated_at: string;
          user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          category_key: string;
          created_at?: string;
          id?: string;
          is_fixed?: boolean;
          label_en: string;
          label_ro: string;
          updated_at?: string;
          user_id?: string | null;
        };
        Update: {
          category_key?: string;
          created_at?: string;
          id?: string;
          is_fixed?: boolean;
          label_en?: string;
          label_ro?: string;
          updated_at?: string;
          user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'ad_blocked_categories_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      ad_bookings: {
        Row: {
          campaign_id: string;
          cancelled_at: string | null;
          created_at: string;
          ends_on: string;
          id: string;
          slot_key: string;
          starts_on: string;
          target_categories: string[];
          target_languages: string[];
          target_tags: string[];
          updated_at: string;
          user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          campaign_id: string;
          cancelled_at?: string | null;
          created_at?: string;
          ends_on: string;
          id?: string;
          slot_key: string;
          starts_on: string;
          target_categories?: string[];
          target_languages?: string[];
          target_tags?: string[];
          updated_at?: string;
          user_id?: string | null;
        };
        Update: {
          campaign_id?: string;
          cancelled_at?: string | null;
          created_at?: string;
          ends_on?: string;
          id?: string;
          slot_key?: string;
          starts_on?: string;
          target_categories?: string[];
          target_languages?: string[];
          target_tags?: string[];
          updated_at?: string;
          user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'ad_bookings_campaign_id_fkey';
            columns: ['campaign_id'];
            isOneToOne: false;
            referencedRelation: 'sponsor_campaigns';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'ad_bookings_slot_key_fkey';
            columns: ['slot_key'];
            isOneToOne: false;
            referencedRelation: 'ad_slots';
            referencedColumns: ['slot_key'];
          },
          {
            foreignKeyName: 'ad_bookings_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      ad_slots: {
        Row: {
          created_at: string;
          format: Database['public']['Enums']['ad_format'];
          id: string;
          is_on: boolean;
          page_key: string;
          position: number;
          slot_key: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          format: Database['public']['Enums']['ad_format'];
          id?: string;
          is_on?: boolean;
          page_key: string;
          position: number;
          slot_key: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          format?: Database['public']['Enums']['ad_format'];
          id?: string;
          is_on?: boolean;
          page_key?: string;
          position?: number;
          slot_key?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      age_check_attempts: {
        Row: {
          created_at: string;
          id: string;
          method: Database['public']['Enums']['age_check_method'];
          outcome: string;
          threshold: number;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          method: Database['public']['Enums']['age_check_method'];
          outcome: string;
          threshold: number;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          method?: Database['public']['Enums']['age_check_method'];
          outcome?: string;
          threshold?: number;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'age_check_attempts_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      age_check_sessions: {
        Row: {
          created_at: string;
          expires_at: string;
          id: string;
          threshold: number;
          updated_at: string;
          user_id: string;
          yoti_session_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          expires_at: string;
          id?: string;
          threshold: number;
          updated_at?: string;
          user_id: string;
          yoti_session_id: string;
        };
        Update: {
          created_at?: string;
          expires_at?: string;
          id?: string;
          threshold?: number;
          updated_at?: string;
          user_id?: string;
          yoti_session_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'age_check_sessions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      age_proof_files: {
        Row: {
          created_at: string;
          document_kind: string | null;
          id: string;
          manual_age_check_id: string;
          object_name: string;
          role: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          document_kind?: string | null;
          id?: string;
          manual_age_check_id: string;
          object_name: string;
          role: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          document_kind?: string | null;
          id?: string;
          manual_age_check_id?: string;
          object_name?: string;
          role?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'age_proof_files_manual_age_check_id_fkey';
            columns: ['manual_age_check_id'];
            isOneToOne: false;
            referencedRelation: 'manual_age_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'age_proof_files_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      age_proof_guardian_links: {
        Row: {
          answered_at: string | null;
          created_at: string;
          expires_at: string;
          guardian_email: string;
          id: string;
          issued_names: string[];
          language: string;
          manual_age_check_id: string;
          status: string;
          token_hash: string;
          updated_at: string;
          user_id: string;
          guardian_link_state: string | null;
        };
        ComputedFields: 'guardian_link_state';
        Insert: {
          answered_at?: string | null;
          created_at?: string;
          expires_at: string;
          guardian_email: string;
          id?: string;
          issued_names?: string[];
          language: string;
          manual_age_check_id: string;
          status?: string;
          token_hash: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          answered_at?: string | null;
          created_at?: string;
          expires_at?: string;
          guardian_email?: string;
          id?: string;
          issued_names?: string[];
          language?: string;
          manual_age_check_id?: string;
          status?: string;
          token_hash?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'age_proof_guardian_links_manual_age_check_id_fkey';
            columns: ['manual_age_check_id'];
            isOneToOne: false;
            referencedRelation: 'manual_age_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'age_proof_guardian_links_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      appeals: {
        Row: {
          created_at: string;
          decided_at: string | null;
          decided_by_original_decider: boolean;
          decided_by_user_id: string | null;
          decision_note: string | null;
          explanation: string;
          id: string;
          message_to_person: string | null;
          original_decider_user_id: string | null;
          owner_reviewed_at: string | null;
          owner_reviewed_by_user_id: string | null;
          received_on: string | null;
          recorded_by_user_id: string | null;
          reference: string;
          statement_id: string;
          status: Database['public']['Enums']['appeal_status'];
          updated_at: string;
          user_id: string;
          appeal_needs_email: boolean | null;
          queue_appeal_outcome: undefined | null;
        };
        ComputedFields: 'appeal_needs_email' | 'queue_appeal_outcome';
        Insert: {
          created_at?: string;
          decided_at?: string | null;
          decided_by_original_decider?: boolean;
          decided_by_user_id?: string | null;
          decision_note?: string | null;
          explanation: string;
          id?: string;
          message_to_person?: string | null;
          original_decider_user_id?: string | null;
          owner_reviewed_at?: string | null;
          owner_reviewed_by_user_id?: string | null;
          received_on?: string | null;
          recorded_by_user_id?: string | null;
          reference: string;
          statement_id: string;
          status?: Database['public']['Enums']['appeal_status'];
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          decided_at?: string | null;
          decided_by_original_decider?: boolean;
          decided_by_user_id?: string | null;
          decision_note?: string | null;
          explanation?: string;
          id?: string;
          message_to_person?: string | null;
          original_decider_user_id?: string | null;
          owner_reviewed_at?: string | null;
          owner_reviewed_by_user_id?: string | null;
          received_on?: string | null;
          recorded_by_user_id?: string | null;
          reference?: string;
          statement_id?: string;
          status?: Database['public']['Enums']['appeal_status'];
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'appeals_decided_by_user_id_fkey';
            columns: ['decided_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'appeals_original_decider_user_id_fkey';
            columns: ['original_decider_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'appeals_owner_reviewed_by_user_id_fkey';
            columns: ['owner_reviewed_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'appeals_recorded_by_user_id_fkey';
            columns: ['recorded_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'appeals_statement_id_fkey';
            columns: ['statement_id'];
            isOneToOne: false;
            referencedRelation: 'statements_of_reasons';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'appeals_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      assignment_reminders: {
        Row: {
          created_at: string;
          due_at: string;
          id: string;
          thread_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          due_at: string;
          id?: string;
          thread_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          due_at?: string;
          id?: string;
          thread_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'assignment_reminders_thread_id_fkey';
            columns: ['thread_id'];
            isOneToOne: false;
            referencedRelation: 'forum_threads';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'assignment_reminders_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      audit_log: {
        Row: {
          action: string;
          actor: Database['public']['Enums']['audit_actor'];
          after_values: Json | null;
          before_values: Json | null;
          created_at: string;
          id: string;
          reason: string | null;
          target_id: string | null;
          target_type: string;
          target_user_id: string | null;
          user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          action: string;
          actor?: Database['public']['Enums']['audit_actor'];
          after_values?: Json | null;
          before_values?: Json | null;
          created_at?: string;
          id?: string;
          reason?: string | null;
          target_id?: string | null;
          target_type: string;
          target_user_id?: string | null;
          user_id?: string | null;
        };
        Update: {
          action?: string;
          actor?: Database['public']['Enums']['audit_actor'];
          after_values?: Json | null;
          before_values?: Json | null;
          created_at?: string;
          id?: string;
          reason?: string | null;
          target_id?: string | null;
          target_type?: string;
          target_user_id?: string | null;
          user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'audit_log_target_user_id_fkey';
            columns: ['target_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'audit_log_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      banned_account_copy_links: {
        Row: {
          checked_at: string | null;
          checked_by_user_id: string | null;
          checked_for: string[] | null;
          created_at: string;
          expires_at: string | null;
          id: string;
          opened_at: string | null;
          sanction_id: string;
          sent_at: string | null;
          token_hash: string | null;
          updated_at: string;
          user_id: string;
          banned_copy_link_state: string | null;
        };
        ComputedFields: 'banned_copy_link_state';
        Insert: {
          checked_at?: string | null;
          checked_by_user_id?: string | null;
          checked_for?: string[] | null;
          created_at?: string;
          expires_at?: string | null;
          id?: string;
          opened_at?: string | null;
          sanction_id: string;
          sent_at?: string | null;
          token_hash?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          checked_at?: string | null;
          checked_by_user_id?: string | null;
          checked_for?: string[] | null;
          created_at?: string;
          expires_at?: string | null;
          id?: string;
          opened_at?: string | null;
          sanction_id?: string;
          sent_at?: string | null;
          token_hash?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'banned_account_copy_links_checked_by_user_id_fkey';
            columns: ['checked_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'banned_account_copy_links_sanction_id_fkey';
            columns: ['sanction_id'];
            isOneToOne: true;
            referencedRelation: 'sanctions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'banned_account_copy_links_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      banned_email_hashes: {
        Row: {
          created_at: string;
          email_hash: string;
          id: string;
          sanction_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          email_hash: string;
          id?: string;
          sanction_id: string;
        };
        Update: {
          created_at?: string;
          email_hash?: string;
          id?: string;
          sanction_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'banned_email_hashes_sanction_id_fkey';
            columns: ['sanction_id'];
            isOneToOne: false;
            referencedRelation: 'sanctions';
            referencedColumns: ['id'];
          },
        ];
      };
      blocks: {
        Row: {
          blocked_user_id: string;
          created_at: string;
          id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          blocked_user_id: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          blocked_user_id?: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'blocks_blocked_user_id_fkey';
            columns: ['blocked_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'blocks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      brand_assets: {
        Row: {
          created_at: string;
          earlier_picture_id: string | null;
          id: string;
          picture_id: string;
          slot: Database['public']['Enums']['brand_asset_slot'];
          updated_at: string;
          user_id: string;
          brand_shown_picture: string | null;
          brand_slot_json: Json | null;
        };
        ComputedFields: 'brand_shown_picture' | 'brand_slot_json';
        Insert: {
          created_at?: string;
          earlier_picture_id?: string | null;
          id?: string;
          picture_id: string;
          slot: Database['public']['Enums']['brand_asset_slot'];
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          earlier_picture_id?: string | null;
          id?: string;
          picture_id?: string;
          slot?: Database['public']['Enums']['brand_asset_slot'];
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'brand_assets_earlier_picture_id_fkey';
            columns: ['earlier_picture_id'];
            isOneToOne: false;
            referencedRelation: 'picture_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'brand_assets_picture_id_fkey';
            columns: ['picture_id'];
            isOneToOne: false;
            referencedRelation: 'picture_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'brand_assets_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      call_log: {
        Row: {
          app_version: string;
          call_kind: string;
          call_name: string;
          called_at: string;
          created_at: string;
          duration_ms: number;
          error_code: string | null;
          http_method: string;
          id: string;
          outcome: string;
          route_path: string;
          status_code: number;
          updated_at: string;
          user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          app_version: string;
          call_kind: string;
          call_name: string;
          called_at?: string;
          created_at?: string;
          duration_ms: number;
          error_code?: string | null;
          http_method: string;
          id?: string;
          outcome: string;
          route_path: string;
          status_code: number;
          updated_at?: string;
          user_id?: string | null;
        };
        Update: {
          app_version?: string;
          call_kind?: string;
          call_name?: string;
          called_at?: string;
          created_at?: string;
          duration_ms?: number;
          error_code?: string | null;
          http_method?: string;
          id?: string;
          outcome?: string;
          route_path?: string;
          status_code?: number;
          updated_at?: string;
          user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'call_log_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      campaign_daily_stats: {
        Row: {
          campaign_id: string;
          clicks: number;
          counted_on: string;
          impressions: number;
        };
        ComputedFields: never;
        Insert: {
          campaign_id: string;
          clicks?: number;
          counted_on: string;
          impressions?: number;
        };
        Update: {
          campaign_id?: string;
          clicks?: number;
          counted_on?: string;
          impressions?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'campaign_daily_stats_campaign_id_fkey';
            columns: ['campaign_id'];
            isOneToOne: false;
            referencedRelation: 'sponsor_campaigns';
            referencedColumns: ['id'];
          },
        ];
      };
      canva_connections: {
        Row: {
          access_expires_at: string;
          access_token_ciphertext: string;
          created_at: string;
          id: string;
          refresh_token_ciphertext: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          access_expires_at: string;
          access_token_ciphertext: string;
          created_at?: string;
          id?: string;
          refresh_token_ciphertext: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          access_expires_at?: string;
          access_token_ciphertext?: string;
          created_at?: string;
          id?: string;
          refresh_token_ciphertext?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'canva_connections_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      case_account_links: {
        Row: {
          case_id: string;
          created_at: string;
          id: string;
          linked_by_user_id: string | null;
          linked_user_id: string;
          reason: string;
          remove_reason: string | null;
          removed_at: string | null;
          removed_by_user_id: string | null;
          source: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          case_id: string;
          created_at?: string;
          id?: string;
          linked_by_user_id?: string | null;
          linked_user_id: string;
          reason: string;
          remove_reason?: string | null;
          removed_at?: string | null;
          removed_by_user_id?: string | null;
          source: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          case_id?: string;
          created_at?: string;
          id?: string;
          linked_by_user_id?: string | null;
          linked_user_id?: string;
          reason?: string;
          remove_reason?: string | null;
          removed_at?: string | null;
          removed_by_user_id?: string | null;
          source?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'case_account_links_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'case_account_links_linked_by_user_id_fkey';
            columns: ['linked_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'case_account_links_linked_user_id_fkey';
            columns: ['linked_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'case_account_links_removed_by_user_id_fkey';
            columns: ['removed_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'case_account_links_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      case_actions: {
        Row: {
          action: Database['public']['Enums']['moderation_action'];
          case_id: string;
          created_at: string;
          id: string;
          note: string;
          sent_message: boolean;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          action: Database['public']['Enums']['moderation_action'];
          case_id: string;
          created_at?: string;
          id?: string;
          note: string;
          sent_message?: boolean;
          user_id: string;
        };
        Update: {
          action?: Database['public']['Enums']['moderation_action'];
          case_id?: string;
          created_at?: string;
          id?: string;
          note?: string;
          sent_message?: boolean;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'case_actions_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'case_actions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      case_kept_texts: {
        Row: {
          case_id: string;
          id: string;
          kept_at: string;
          report_reference: string;
          user_id: string;
          words: NonNullable<Json>;
          words_hash: string;
        };
        ComputedFields: never;
        Insert: {
          case_id: string;
          id?: string;
          kept_at?: string;
          report_reference: string;
          user_id: string;
          words: NonNullable<Json>;
          words_hash: string;
        };
        Update: {
          case_id?: string;
          id?: string;
          kept_at?: string;
          report_reference?: string;
          user_id?: string;
          words?: NonNullable<Json>;
          words_hash?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'case_kept_texts_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'case_kept_texts_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      case_messages: {
        Row: {
          case_id: string;
          created_at: string;
          id: string;
          user_id: string;
          words: string;
        };
        ComputedFields: never;
        Insert: {
          case_id: string;
          created_at?: string;
          id?: string;
          user_id: string;
          words: string;
        };
        Update: {
          case_id?: string;
          created_at?: string;
          id?: string;
          user_id?: string;
          words?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'case_messages_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: true;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'case_messages_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      cases: {
        Row: {
          ban_asked_at: string | null;
          ban_asked_by_user_id: string | null;
          claimed_at: string | null;
          claimed_by_user_id: string | null;
          created_at: string;
          deadline_at: string;
          decided_at: string | null;
          decided_by_user_id: string | null;
          decision: Database['public']['Enums']['moderation_action'] | null;
          disabled_at: string | null;
          id: string;
          is_safeguarding: boolean;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          preserve_until: string | null;
          received_at: string;
          reference: string;
          report_count: number;
          reporter_under_18: boolean;
          source: Database['public']['Enums']['case_source'];
          status: Database['public']['Enums']['case_status'];
          tier: Database['public']['Enums']['case_tier'];
          top_reason: Database['public']['Enums']['report_reason'] | null;
          translated_at: string | null;
          updated_at: string;
          user_id: string;
          add_copied_work_note: undefined | null;
          case_item_content: Json | null;
          case_item_parts: {
            part: Json;
            place: number;
          } | null;
          case_kept_parts: {
            part: Json;
            place: number;
          } | null;
          case_translation_parts: Json | null;
          end_ban_hold: undefined | null;
          is_child_safety_case: boolean | null;
          may_confirm_ban: boolean | null;
          may_read_case_in_firefox: boolean | null;
          may_translate_case: boolean | null;
          order_timeline_json: Json | null;
          require_story_restrictable_by_case: undefined | null;
          statement_ground_for_case: {
            ground: Database['public']['Enums']['statement_ground'];
            ground_key: string;
          } | null;
        };
        ComputedFields:
          | 'add_copied_work_note'
          | 'case_item_content'
          | 'case_item_parts'
          | 'case_kept_parts'
          | 'case_translation_parts'
          | 'end_ban_hold'
          | 'is_child_safety_case'
          | 'may_confirm_ban'
          | 'may_read_case_in_firefox'
          | 'may_translate_case'
          | 'order_timeline_json'
          | 'require_story_restrictable_by_case'
          | 'statement_ground_for_case';
        Insert: {
          ban_asked_at?: string | null;
          ban_asked_by_user_id?: string | null;
          claimed_at?: string | null;
          claimed_by_user_id?: string | null;
          created_at?: string;
          deadline_at: string;
          decided_at?: string | null;
          decided_by_user_id?: string | null;
          decision?: Database['public']['Enums']['moderation_action'] | null;
          disabled_at?: string | null;
          id?: string;
          is_safeguarding?: boolean;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          preserve_until?: string | null;
          received_at?: string;
          reference: string;
          report_count?: number;
          reporter_under_18?: boolean;
          source: Database['public']['Enums']['case_source'];
          status?: Database['public']['Enums']['case_status'];
          tier: Database['public']['Enums']['case_tier'];
          top_reason?: Database['public']['Enums']['report_reason'] | null;
          translated_at?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          ban_asked_at?: string | null;
          ban_asked_by_user_id?: string | null;
          claimed_at?: string | null;
          claimed_by_user_id?: string | null;
          created_at?: string;
          deadline_at?: string;
          decided_at?: string | null;
          decided_by_user_id?: string | null;
          decision?: Database['public']['Enums']['moderation_action'] | null;
          disabled_at?: string | null;
          id?: string;
          is_safeguarding?: boolean;
          item_id?: string;
          item_type?: Database['public']['Enums']['reportable_type'];
          preserve_until?: string | null;
          received_at?: string;
          reference?: string;
          report_count?: number;
          reporter_under_18?: boolean;
          source?: Database['public']['Enums']['case_source'];
          status?: Database['public']['Enums']['case_status'];
          tier?: Database['public']['Enums']['case_tier'];
          top_reason?: Database['public']['Enums']['report_reason'] | null;
          translated_at?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'cases_ban_asked_by_user_id_fkey';
            columns: ['ban_asked_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'cases_claimed_by_user_id_fkey';
            columns: ['claimed_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'cases_decided_by_user_id_fkey';
            columns: ['decided_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'cases_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      categories: {
        Row: {
          created_at: string;
          id: string;
          position: number;
          slug: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          position: number;
          slug: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          position?: number;
          slug?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      certificates: {
        Row: {
          award_slot: number;
          class_name: string | null;
          code: string;
          contest_id: string | null;
          created_at: string;
          crest_picture_id: string | null;
          id: string;
          look_colour: string;
          look_crest_colours: string;
          look_pattern: string;
          look_seal: string;
          programme_name: string;
          result: Database['public']['Enums']['certificate_result'];
          revoke_reason: string | null;
          revoked_at: string | null;
          revoked_by_user_id: string | null;
          school_name: string | null;
          signed_at: string;
          space_id: string | null;
          teacher_name: string | null;
          teacher_user_id: string | null;
          updated_at: string;
          user_id: string;
          certificate_crest_json: Json | null;
          certificate_shown_name: string | null;
          certificate_status: string | null;
        };
        ComputedFields: 'certificate_crest_json' | 'certificate_shown_name' | 'certificate_status';
        Insert: {
          award_slot?: never;
          class_name?: string | null;
          code: string;
          contest_id?: string | null;
          created_at?: string;
          crest_picture_id?: string | null;
          id?: string;
          look_colour?: string;
          look_crest_colours?: string;
          look_pattern?: string;
          look_seal?: string;
          programme_name: string;
          result: Database['public']['Enums']['certificate_result'];
          revoke_reason?: string | null;
          revoked_at?: string | null;
          revoked_by_user_id?: string | null;
          school_name?: string | null;
          signed_at?: string;
          space_id?: string | null;
          teacher_name?: string | null;
          teacher_user_id?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          award_slot?: never;
          class_name?: string | null;
          code?: string;
          contest_id?: string | null;
          created_at?: string;
          crest_picture_id?: string | null;
          id?: string;
          look_colour?: string;
          look_crest_colours?: string;
          look_pattern?: string;
          look_seal?: string;
          programme_name?: string;
          result?: Database['public']['Enums']['certificate_result'];
          revoke_reason?: string | null;
          revoked_at?: string | null;
          revoked_by_user_id?: string | null;
          school_name?: string | null;
          signed_at?: string;
          space_id?: string | null;
          teacher_name?: string | null;
          teacher_user_id?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'certificates_contest_id_fkey';
            columns: ['contest_id'];
            isOneToOne: false;
            referencedRelation: 'contests';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'certificates_crest_picture_id_fkey';
            columns: ['crest_picture_id'];
            isOneToOne: false;
            referencedRelation: 'picture_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'certificates_revoked_by_user_id_fkey';
            columns: ['revoked_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'certificates_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'certificates_teacher_user_id_fkey';
            columns: ['teacher_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'certificates_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_embeds: {
        Row: {
          author_name: string | null;
          chapter_id: string;
          created_at: string;
          deleted_at: string | null;
          id: string;
          media_path: string;
          service: Database['public']['Enums']['embed_service'];
          source_url: string;
          title: string | null;
          updated_at: string;
          user_id: string;
          embed_json: Json | null;
        };
        ComputedFields: 'embed_json';
        Insert: {
          author_name?: string | null;
          chapter_id: string;
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          media_path: string;
          service: Database['public']['Enums']['embed_service'];
          source_url: string;
          title?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          author_name?: string | null;
          chapter_id?: string;
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          media_path?: string;
          service?: Database['public']['Enums']['embed_service'];
          source_url?: string;
          title?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_embeds_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapter_embeds_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_finishes: {
        Row: {
          chapter_id: string;
          read_on: string;
          total: number;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          read_on: string;
          total?: number;
        };
        Update: {
          chapter_id?: string;
          read_on?: string;
          total?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_finishes_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_likes: {
        Row: {
          chapter_id: string;
          created_at: string;
          id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          chapter_id?: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_likes_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapter_likes_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_moves: {
        Row: {
          chapter_id: string;
          created_at: string;
          from_position: number;
          id: string;
          story_id: string;
          to_position: number;
          updated_at: string;
          user_id: string;
          was_picked: boolean;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          created_at?: string;
          from_position: number;
          id?: string;
          story_id: string;
          to_position: number;
          updated_at?: string;
          user_id: string;
          was_picked?: boolean;
        };
        Update: {
          chapter_id?: string;
          created_at?: string;
          from_position?: number;
          id?: string;
          story_id?: string;
          to_position?: number;
          updated_at?: string;
          user_id?: string;
          was_picked?: boolean;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_moves_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapter_moves_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapter_moves_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_plan_characters: {
        Row: {
          chapter_id: string;
          character_id: string;
          created_at: string;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          character_id: string;
          created_at?: string;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          chapter_id?: string;
          character_id?: string;
          created_at?: string;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_plan_characters_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapter_plans';
            referencedColumns: ['chapter_id'];
          },
          {
            foreignKeyName: 'chapter_plan_characters_character_id_fkey';
            columns: ['character_id'];
            isOneToOne: false;
            referencedRelation: 'story_characters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapter_plan_characters_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'chapter_plan_characters_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_plans: {
        Row: {
          act_id: string | null;
          chapter_id: string;
          created_at: string;
          kind: string;
          location: string;
          planning_status: string;
          pov_character_id: string | null;
          pov_is_narrator: boolean;
          story_id: string;
          summary: string;
          updated_at: string;
          user_id: string;
          word_target: number | null;
          world_date: string;
          world_sort: number | null;
        };
        ComputedFields: never;
        Insert: {
          act_id?: string | null;
          chapter_id: string;
          created_at?: string;
          kind?: string;
          location?: string;
          planning_status?: string;
          pov_character_id?: string | null;
          pov_is_narrator?: boolean;
          story_id: string;
          summary?: string;
          updated_at?: string;
          user_id: string;
          word_target?: number | null;
          world_date?: string;
          world_sort?: number | null;
        };
        Update: {
          act_id?: string | null;
          chapter_id?: string;
          created_at?: string;
          kind?: string;
          location?: string;
          planning_status?: string;
          pov_character_id?: string | null;
          pov_is_narrator?: boolean;
          story_id?: string;
          summary?: string;
          updated_at?: string;
          user_id?: string;
          word_target?: number | null;
          world_date?: string;
          world_sort?: number | null;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_plans_act_id_fkey';
            columns: ['act_id'];
            isOneToOne: false;
            referencedRelation: 'story_plan_acts';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapter_plans_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: true;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapter_plans_pov_character_id_fkey';
            columns: ['pov_character_id'];
            isOneToOne: false;
            referencedRelation: 'story_characters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapter_plans_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'chapter_plans_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_reads: {
        Row: {
          chapter_id: string;
          read_on: string;
          total: number;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          read_on: string;
          total?: number;
        };
        Update: {
          chapter_id?: string;
          read_on?: string;
          total?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_reads_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_reads_by_country: {
        Row: {
          chapter_id: string;
          country_code: string;
          read_on: string;
          total: number;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          country_code: string;
          read_on: string;
          total?: number;
        };
        Update: {
          chapter_id?: string;
          country_code?: string;
          read_on?: string;
          total?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_reads_by_country_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_reads_by_hour: {
        Row: {
          chapter_id: string;
          read_hour: number;
          read_on: string;
          total: number;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          read_hour: number;
          read_on: string;
          total?: number;
        };
        Update: {
          chapter_id?: string;
          read_hour?: number;
          read_on?: string;
          total?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_reads_by_hour_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_reads_by_source: {
        Row: {
          chapter_id: string;
          read_on: string;
          read_source: string;
          total: number;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          read_on: string;
          read_source: string;
          total?: number;
        };
        Update: {
          chapter_id?: string;
          read_on?: string;
          read_source?: string;
          total?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_reads_by_source_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_revisions: {
        Row: {
          body: string;
          chapter_id: string;
          created_at: string;
          created_by_user_id: string;
          id: string;
          layout_fields: Json | null;
          reason: Database['public']['Enums']['revision_reason'];
          title: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          body: string;
          chapter_id: string;
          created_at?: string;
          created_by_user_id: string;
          id?: string;
          layout_fields?: Json | null;
          reason: Database['public']['Enums']['revision_reason'];
          title: string;
          user_id: string;
        };
        Update: {
          body?: string;
          chapter_id?: string;
          created_at?: string;
          created_by_user_id?: string;
          id?: string;
          layout_fields?: Json | null;
          reason?: Database['public']['Enums']['revision_reason'];
          title?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_revisions_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapter_revisions_created_by_user_id_fkey';
            columns: ['created_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapter_revisions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_scenes: {
        Row: {
          chapter_id: string;
          created_at: string;
          id: string;
          position: number;
          pov_character_id: string | null;
          status: string;
          story_id: string;
          summary: string;
          title: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          created_at?: string;
          id?: string;
          position: number;
          pov_character_id?: string | null;
          status?: string;
          story_id: string;
          summary?: string;
          title: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          chapter_id?: string;
          created_at?: string;
          id?: string;
          position?: number;
          pov_character_id?: string | null;
          status?: string;
          story_id?: string;
          summary?: string;
          title?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_scenes_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapter_plans';
            referencedColumns: ['chapter_id'];
          },
          {
            foreignKeyName: 'chapter_scenes_pov_character_id_fkey';
            columns: ['pov_character_id'];
            isOneToOne: false;
            referencedRelation: 'story_characters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapter_scenes_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'chapter_scenes_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      chapter_shares: {
        Row: {
          chapter_id: string;
          shared_on: string;
          total: number;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          shared_on: string;
          total?: number;
        };
        Update: {
          chapter_id?: string;
          shared_on?: string;
          total?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'chapter_shares_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
        ];
      };
      chapters: {
        Row: {
          code: string;
          created_at: string;
          deleted_at: string | null;
          draft_body: string;
          draft_layout_fields: Json | null;
          draft_saved_at: string | null;
          draft_title: string;
          draft_version: number;
          edited_at: string | null;
          first_published_at: string | null;
          id: string;
          is_last: boolean;
          is_poem: boolean;
          kind: string;
          last_published_at: string | null;
          layout: string;
          own_rating: Database['public']['Enums']['story_rating'] | null;
          poem_alignment: string;
          position: number;
          published_body: string | null;
          published_layout_fields: Json | null;
          published_title: string | null;
          published_word_count: number | null;
          scheduled_for: string | null;
          show_line_numbers: boolean;
          status: Database['public']['Enums']['chapter_status'];
          story_id: string;
          tell_followers: boolean;
          translation_of_chapter_id: string | null;
          unpublished_at: string | null;
          updated_at: string;
          user_id: string;
          word_count: number;
          chapter_gate_outcome: string | null;
          chapter_own_rating_shown: Database['public']['Enums']['story_rating'] | null;
          chapter_publish_now: undefined | null;
          first_reader_chapter_place: Json | null;
          first_reader_draft: {
            body: string;
            chapter_title: string;
            language_code: string;
            layout: string;
            pictures_left_out: boolean;
            poem_alignment: string;
            rating: Database['public']['Enums']['story_rating'];
            show_line_numbers: boolean;
            story_title: string;
          } | null;
          first_reader_share_problem: string | null;
          first_reader_suggestions: Json | null;
          guess_game_chapter_fits: boolean | null;
          is_adult_chapter_refused: boolean | null;
          mark_chapter_last: undefined | null;
        };
        ComputedFields:
          | 'chapter_gate_outcome'
          | 'chapter_own_rating_shown'
          | 'chapter_publish_now'
          | 'first_reader_chapter_place'
          | 'first_reader_draft'
          | 'first_reader_share_problem'
          | 'first_reader_suggestions'
          | 'guess_game_chapter_fits'
          | 'is_adult_chapter_refused'
          | 'mark_chapter_last';
        Insert: {
          code: string;
          created_at?: string;
          deleted_at?: string | null;
          draft_body?: string;
          draft_layout_fields?: Json | null;
          draft_saved_at?: string | null;
          draft_title?: string;
          draft_version?: number;
          edited_at?: string | null;
          first_published_at?: string | null;
          id?: string;
          is_last?: boolean;
          is_poem?: boolean;
          kind?: string;
          last_published_at?: string | null;
          layout?: string;
          own_rating?: Database['public']['Enums']['story_rating'] | null;
          poem_alignment?: string;
          position: number;
          published_body?: string | null;
          published_layout_fields?: Json | null;
          published_title?: string | null;
          published_word_count?: number | null;
          scheduled_for?: string | null;
          show_line_numbers?: boolean;
          status?: Database['public']['Enums']['chapter_status'];
          story_id: string;
          tell_followers?: boolean;
          translation_of_chapter_id?: string | null;
          unpublished_at?: string | null;
          updated_at?: string;
          user_id: string;
          word_count?: number;
        };
        Update: {
          code?: string;
          created_at?: string;
          deleted_at?: string | null;
          draft_body?: string;
          draft_layout_fields?: Json | null;
          draft_saved_at?: string | null;
          draft_title?: string;
          draft_version?: number;
          edited_at?: string | null;
          first_published_at?: string | null;
          id?: string;
          is_last?: boolean;
          is_poem?: boolean;
          kind?: string;
          last_published_at?: string | null;
          layout?: string;
          own_rating?: Database['public']['Enums']['story_rating'] | null;
          poem_alignment?: string;
          position?: number;
          published_body?: string | null;
          published_layout_fields?: Json | null;
          published_title?: string | null;
          published_word_count?: number | null;
          scheduled_for?: string | null;
          show_line_numbers?: boolean;
          status?: Database['public']['Enums']['chapter_status'];
          story_id?: string;
          tell_followers?: boolean;
          translation_of_chapter_id?: string | null;
          unpublished_at?: string | null;
          updated_at?: string;
          user_id?: string;
          word_count?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'chapters_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapters_translation_of_chapter_id_fkey';
            columns: ['translation_of_chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'chapters_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      character_name_languages: {
        Row: {
          created_at: string;
          has_meaning: boolean;
          kind: string;
          language_slug: string;
          letter: string;
          name_id: number;
          never_random: boolean;
          place: number;
          spot: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          has_meaning?: boolean;
          kind: string;
          language_slug: string;
          letter?: string;
          name_id: number;
          never_random?: boolean;
          place?: number;
          spot?: number;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          has_meaning?: boolean;
          kind?: string;
          language_slug?: string;
          letter?: string;
          name_id?: number;
          never_random?: boolean;
          place?: number;
          spot?: number;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'character_name_languages_language_slug_fkey';
            columns: ['language_slug'];
            isOneToOne: false;
            referencedRelation: 'name_languages';
            referencedColumns: ['slug'];
          },
          {
            foreignKeyName: 'character_name_languages_name_id_fkey';
            columns: ['name_id'];
            isOneToOne: false;
            referencedRelation: 'character_names';
            referencedColumns: ['id'];
          },
        ];
      };
      character_name_meanings: {
        Row: {
          created_at: string;
          name_id: number;
          position: number;
          updated_at: string;
          word_id: number;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          name_id: number;
          position?: number;
          updated_at?: string;
          word_id: number;
        };
        Update: {
          created_at?: string;
          name_id?: number;
          position?: number;
          updated_at?: string;
          word_id?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'character_name_meanings_name_id_fkey';
            columns: ['name_id'];
            isOneToOne: false;
            referencedRelation: 'character_names';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'character_name_meanings_word_id_fkey';
            columns: ['word_id'];
            isOneToOne: false;
            referencedRelation: 'name_meaning_words';
            referencedColumns: ['id'];
          },
        ];
      };
      character_name_pages: {
        Row: {
          created_at: string;
          kind: string;
          language_slug: string;
          letter: string;
          letter_order: number;
          meanings: NonNullable<Json>;
          names: number;
          page: number;
          starts_with: string;
          uncertain_names: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          kind: string;
          language_slug: string;
          letter: string;
          letter_order: number;
          meanings?: NonNullable<Json>;
          names: number;
          page: number;
          starts_with: string;
          uncertain_names: number;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          kind?: string;
          language_slug?: string;
          letter?: string;
          letter_order?: number;
          meanings?: NonNullable<Json>;
          names?: number;
          page?: number;
          starts_with?: string;
          uncertain_names?: number;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'character_name_pages_language_slug_fkey';
            columns: ['language_slug'];
            isOneToOne: false;
            referencedRelation: 'name_languages';
            referencedColumns: ['slug'];
          },
        ];
      };
      character_names: {
        Row: {
          created_at: string;
          has_meaning: boolean;
          id: number;
          is_origin_uncertain: boolean;
          kind: string;
          letter: string;
          meaning_source: string | null;
          name: string;
          never_random: boolean;
          spot: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          has_meaning?: boolean;
          id?: never;
          is_origin_uncertain?: boolean;
          kind: string;
          letter?: string;
          meaning_source?: string | null;
          name: string;
          never_random?: boolean;
          spot?: number;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          has_meaning?: boolean;
          id?: never;
          is_origin_uncertain?: boolean;
          kind?: string;
          letter?: string;
          meaning_source?: string | null;
          name?: string;
          never_random?: boolean;
          spot?: number;
          updated_at?: string;
        };
        Relationships: [];
      };
      class_chapter_opens: {
        Row: {
          chapter_id: string;
          created_at: string;
          id: string;
          space_id: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          created_at?: string;
          id?: string;
          space_id: string;
          user_id: string;
        };
        Update: {
          chapter_id?: string;
          created_at?: string;
          id?: string;
          space_id?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'class_chapter_opens_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_chapter_opens_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_chapter_opens_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      class_competition_criteria: {
        Row: {
          competition_id: string;
          created_at: string;
          description: string;
          id: string;
          label: string;
          max_points: number;
          outcomes: string[];
          position: number;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          competition_id: string;
          created_at?: string;
          description: string;
          id?: string;
          label: string;
          max_points: number;
          outcomes: string[];
          position: number;
          user_id: string;
        };
        Update: {
          competition_id?: string;
          created_at?: string;
          description?: string;
          id?: string;
          label?: string;
          max_points?: number;
          outcomes?: string[];
          position?: number;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'class_competition_criteria_competition_id_fkey';
            columns: ['competition_id'];
            isOneToOne: false;
            referencedRelation: 'class_competitions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_competition_criteria_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      class_competition_entrants: {
        Row: {
          competition_id: string;
          created_at: string;
          id: string;
          space_id: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          competition_id: string;
          created_at?: string;
          id?: string;
          space_id: string;
          user_id: string;
        };
        Update: {
          competition_id?: string;
          created_at?: string;
          id?: string;
          space_id?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'class_competition_entrants_competition_id_fkey';
            columns: ['competition_id'];
            isOneToOne: false;
            referencedRelation: 'class_competitions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_competition_entrants_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_competition_entrants_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      class_competition_results: {
        Row: {
          competition_id: string;
          created_at: string;
          id: string;
          pupil_user_id: string;
          readers_choice: boolean;
          result: Database['public']['Enums']['certificate_result'];
          user_id: string;
          winner_notice_seen_at: string | null;
          winning_chapter_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          competition_id: string;
          created_at?: string;
          id?: string;
          pupil_user_id: string;
          readers_choice?: boolean;
          result: Database['public']['Enums']['certificate_result'];
          user_id: string;
          winner_notice_seen_at?: string | null;
          winning_chapter_id?: string | null;
        };
        Update: {
          competition_id?: string;
          created_at?: string;
          id?: string;
          pupil_user_id?: string;
          readers_choice?: boolean;
          result?: Database['public']['Enums']['certificate_result'];
          user_id?: string;
          winner_notice_seen_at?: string | null;
          winning_chapter_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'class_competition_results_competition_id_fkey';
            columns: ['competition_id'];
            isOneToOne: false;
            referencedRelation: 'class_competitions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_competition_results_pupil_user_id_fkey';
            columns: ['pupil_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_competition_results_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_competition_results_winning_chapter_id_fkey';
            columns: ['winning_chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
        ];
      };
      class_competition_scores: {
        Row: {
          competition_id: string;
          created_at: string;
          criterion_id: string;
          id: string;
          points: number;
          pupil_user_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          competition_id: string;
          created_at?: string;
          criterion_id: string;
          id?: string;
          points: number;
          pupil_user_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          competition_id?: string;
          created_at?: string;
          criterion_id?: string;
          id?: string;
          points?: number;
          pupil_user_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'class_competition_scores_competition_id_fkey';
            columns: ['competition_id'];
            isOneToOne: false;
            referencedRelation: 'class_competitions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_competition_scores_criterion_id_fkey';
            columns: ['criterion_id'];
            isOneToOne: false;
            referencedRelation: 'class_competition_criteria';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_competition_scores_pupil_user_id_fkey';
            columns: ['pupil_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_competition_scores_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      class_competitions: {
        Row: {
          created_at: string;
          ended_at: string | null;
          ends_at: string;
          ends_on: string;
          id: string;
          name: string;
          published_at: string | null;
          space_id: string;
          starts_at: string;
          starts_on: string;
          updated_at: string;
          user_id: string;
          class_competition_last_day: string | null;
          class_competition_log_details: Json | null;
          class_competition_phase: string | null;
        };
        ComputedFields:
          | 'class_competition_last_day'
          | 'class_competition_log_details'
          | 'class_competition_phase';
        Insert: {
          created_at?: string;
          ended_at?: string | null;
          ends_at: string;
          ends_on: string;
          id?: string;
          name: string;
          published_at?: string | null;
          space_id: string;
          starts_at: string;
          starts_on: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          ended_at?: string | null;
          ends_at?: string;
          ends_on?: string;
          id?: string;
          name?: string;
          published_at?: string | null;
          space_id?: string;
          starts_at?: string;
          starts_on?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'class_competitions_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_competitions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      class_criteria_templates: {
        Row: {
          created_at: string;
          criteria: NonNullable<Json>;
          id: string;
          name: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          criteria: NonNullable<Json>;
          id?: string;
          name: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          criteria?: NonNullable<Json>;
          id?: string;
          name?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'class_criteria_templates_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      class_point_flags: {
        Row: {
          chapter_id: string | null;
          closed_at: string | null;
          closed_by_user_id: string | null;
          created_at: string;
          first_user_id: string | null;
          id: string;
          kind: string;
          note: string | null;
          reporter_user_id: string | null;
          second_user_id: string | null;
          space_id: string;
          updated_at: string;
          week_start: string | null;
        };
        ComputedFields: never;
        Insert: {
          chapter_id?: string | null;
          closed_at?: string | null;
          closed_by_user_id?: string | null;
          created_at?: string;
          first_user_id?: string | null;
          id?: string;
          kind: string;
          note?: string | null;
          reporter_user_id?: string | null;
          second_user_id?: string | null;
          space_id: string;
          updated_at?: string;
          week_start?: string | null;
        };
        Update: {
          chapter_id?: string | null;
          closed_at?: string | null;
          closed_by_user_id?: string | null;
          created_at?: string;
          first_user_id?: string | null;
          id?: string;
          kind?: string;
          note?: string | null;
          reporter_user_id?: string | null;
          second_user_id?: string | null;
          space_id?: string;
          updated_at?: string;
          week_start?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'class_point_flags_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_point_flags_closed_by_user_id_fkey';
            columns: ['closed_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_point_flags_first_user_id_fkey';
            columns: ['first_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_point_flags_reporter_user_id_fkey';
            columns: ['reporter_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_point_flags_second_user_id_fkey';
            columns: ['second_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_point_flags_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
        ];
      };
      class_point_gifts: {
        Row: {
          chapter_id: string;
          created_at: string;
          id: string;
          note: string | null;
          points: number;
          receiver_user_id: string;
          removed_at: string | null;
          removed_by_user_id: string | null;
          removed_reason: string | null;
          space_id: string;
          updated_at: string;
          user_id: string;
          week_start: string;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          created_at?: string;
          id?: string;
          note?: string | null;
          points: number;
          receiver_user_id: string;
          removed_at?: string | null;
          removed_by_user_id?: string | null;
          removed_reason?: string | null;
          space_id: string;
          updated_at?: string;
          user_id: string;
          week_start: string;
        };
        Update: {
          chapter_id?: string;
          created_at?: string;
          id?: string;
          note?: string | null;
          points?: number;
          receiver_user_id?: string;
          removed_at?: string | null;
          removed_by_user_id?: string | null;
          removed_reason?: string | null;
          space_id?: string;
          updated_at?: string;
          user_id?: string;
          week_start?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'class_point_gifts_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_point_gifts_receiver_user_id_fkey';
            columns: ['receiver_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_point_gifts_removed_by_user_id_fkey';
            columns: ['removed_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_point_gifts_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_point_gifts_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      class_teacher_points: {
        Row: {
          chapter_id: string | null;
          created_at: string;
          forum_post_id: string | null;
          id: string;
          note: string | null;
          points: number;
          pupil_user_id: string;
          space_id: string;
          updated_at: string;
          user_id: string;
          class_teacher_points_json: Json | null;
        };
        ComputedFields: 'class_teacher_points_json';
        Insert: {
          chapter_id?: string | null;
          created_at?: string;
          forum_post_id?: string | null;
          id?: string;
          note?: string | null;
          points: number;
          pupil_user_id: string;
          space_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          chapter_id?: string | null;
          created_at?: string;
          forum_post_id?: string | null;
          id?: string;
          note?: string | null;
          points?: number;
          pupil_user_id?: string;
          space_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'class_teacher_points_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_teacher_points_forum_post_id_fkey';
            columns: ['forum_post_id'];
            isOneToOne: false;
            referencedRelation: 'forum_posts';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_teacher_points_pupil_user_id_fkey';
            columns: ['pupil_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_teacher_points_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'class_teacher_points_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      classic_author_old_slugs: {
        Row: {
          author_id: string;
          created_at: string;
          slug: string;
        };
        ComputedFields: never;
        Insert: {
          author_id: string;
          created_at?: string;
          slug: string;
        };
        Update: {
          author_id?: string;
          created_at?: string;
          slug?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'classic_author_old_slugs_author_id_fkey';
            columns: ['author_id'];
            isOneToOne: false;
            referencedRelation: 'classic_authors';
            referencedColumns: ['id'];
          },
        ];
      };
      classic_author_totals: {
        Row: {
          author_id: string;
          country_code: string;
          created_at: string;
          lowest_rating: Database['public']['Enums']['story_rating'] | null;
          newest_work_at: string | null;
          shown_count: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          author_id: string;
          country_code: string;
          created_at?: string;
          lowest_rating?: Database['public']['Enums']['story_rating'] | null;
          newest_work_at?: string | null;
          shown_count: number;
          updated_at?: string;
        };
        Update: {
          author_id?: string;
          country_code?: string;
          created_at?: string;
          lowest_rating?: Database['public']['Enums']['story_rating'] | null;
          newest_work_at?: string | null;
          shown_count?: number;
          updated_at?: string;
        };
        Relationships: [];
      };
      classic_authors: {
        Row: {
          best_story_id: string | null;
          bio_views: NonNullable<Json>;
          birth_year: number | null;
          created_at: string;
          died_year: number | null;
          fun_fact_views: NonNullable<Json>;
          hook_views: NonNullable<Json>;
          id: string;
          is_collection: boolean;
          lede_views: NonNullable<Json>;
          name: string;
          portrait_credit: string | null;
          portrait_licence: string | null;
          portrait_path: string | null;
          portrait_source_url: string | null;
          pronoun: string | null;
          slug: string;
          source_links: NonNullable<Json>;
          staff_edited_fields: string[];
          updated_at: string;
          wikidata_id: string | null;
          works_by_hand: number | null;
        };
        ComputedFields: never;
        Insert: {
          best_story_id?: string | null;
          bio_views?: NonNullable<Json>;
          birth_year?: number | null;
          created_at?: string;
          died_year?: number | null;
          fun_fact_views?: NonNullable<Json>;
          hook_views?: NonNullable<Json>;
          id?: string;
          is_collection?: boolean;
          lede_views?: NonNullable<Json>;
          name: string;
          portrait_credit?: string | null;
          portrait_licence?: string | null;
          portrait_path?: string | null;
          portrait_source_url?: string | null;
          pronoun?: string | null;
          slug: string;
          source_links?: NonNullable<Json>;
          staff_edited_fields?: string[];
          updated_at?: string;
          wikidata_id?: string | null;
          works_by_hand?: number | null;
        };
        Update: {
          best_story_id?: string | null;
          bio_views?: NonNullable<Json>;
          birth_year?: number | null;
          created_at?: string;
          died_year?: number | null;
          fun_fact_views?: NonNullable<Json>;
          hook_views?: NonNullable<Json>;
          id?: string;
          is_collection?: boolean;
          lede_views?: NonNullable<Json>;
          name?: string;
          portrait_credit?: string | null;
          portrait_licence?: string | null;
          portrait_path?: string | null;
          portrait_source_url?: string | null;
          pronoun?: string | null;
          slug?: string;
          source_links?: NonNullable<Json>;
          staff_edited_fields?: string[];
          updated_at?: string;
          wikidata_id?: string | null;
          works_by_hand?: number | null;
        };
        Relationships: [
          {
            foreignKeyName: 'classic_authors_best_story_id_fkey';
            columns: ['best_story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
        ];
      };
      classic_download_checks: {
        Row: {
          checked_at: string;
          confirmed_rights: string[];
          created_at: string;
          is_allowed: boolean;
          refusal_reason: string | null;
          story_id: string;
          text_fingerprint: string;
          text_stamp: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          checked_at?: string;
          confirmed_rights?: string[];
          created_at?: string;
          is_allowed?: boolean;
          refusal_reason?: string | null;
          story_id: string;
          text_fingerprint: string;
          text_stamp: string;
          updated_at?: string;
        };
        Update: {
          checked_at?: string;
          confirmed_rights?: string[];
          created_at?: string;
          is_allowed?: boolean;
          refusal_reason?: string | null;
          story_id?: string;
          text_fingerprint?: string;
          text_stamp?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      classic_download_sources: {
        Row: {
          created_at: string;
          host: string;
          id: string;
          licence_name: string | null;
          licence_url: string | null;
          needs_confirmation: string | null;
          page_text: string;
          path_start: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          host: string;
          id?: string;
          licence_name?: string | null;
          licence_url?: string | null;
          needs_confirmation?: string | null;
          page_text: string;
          path_start?: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          host?: string;
          id?: string;
          licence_name?: string | null;
          licence_url?: string | null;
          needs_confirmation?: string | null;
          page_text?: string;
          path_start?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      classic_works: {
        Row: {
          added_by_user_id: string;
          anthem_kind: string | null;
          created_at: string;
          details_checked: boolean;
          first_published_year: number | null;
          flag_country: string | null;
          kind: Database['public']['Enums']['classic_kind'];
          original_language: string;
          source_title: string;
          source_url: string;
          story_id: string;
          translation_licence_url: string | null;
          translation_rights: string | null;
          translator_died_year: number | null;
          translator_name: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          added_by_user_id: string;
          anthem_kind?: string | null;
          created_at?: string;
          details_checked?: boolean;
          first_published_year?: number | null;
          flag_country?: string | null;
          kind: Database['public']['Enums']['classic_kind'];
          original_language: string;
          source_title: string;
          source_url: string;
          story_id: string;
          translation_licence_url?: string | null;
          translation_rights?: string | null;
          translator_died_year?: number | null;
          translator_name?: string | null;
          updated_at?: string;
        };
        Update: {
          added_by_user_id?: string;
          anthem_kind?: string | null;
          created_at?: string;
          details_checked?: boolean;
          first_published_year?: number | null;
          flag_country?: string | null;
          kind?: Database['public']['Enums']['classic_kind'];
          original_language?: string;
          source_title?: string;
          source_url?: string;
          story_id?: string;
          translation_licence_url?: string | null;
          translation_rights?: string | null;
          translator_died_year?: number | null;
          translator_name?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'classic_works_added_by_user_id_fkey';
            columns: ['added_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'classic_works_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: true;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
        ];
      };
      client_errors: {
        Row: {
          app_version: string;
          browser_family: string;
          created_at: string;
          error_message: string;
          error_name: string;
          id: string;
          route_path: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          app_version: string;
          browser_family: string;
          created_at?: string;
          error_message: string;
          error_name: string;
          id?: string;
          route_path: string;
          updated_at?: string;
        };
        Update: {
          app_version?: string;
          browser_family?: string;
          created_at?: string;
          error_message?: string;
          error_name?: string;
          id?: string;
          route_path?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      cms_versions: {
        Row: {
          content: NonNullable<Json>;
          content_kind: string;
          created_at: string;
          entry_key: string;
          id: string;
          is_removal: boolean;
          language_code: string | null;
          market_code: string | null;
          published_at: string | null;
          show_from: string | null;
          show_until: string | null;
          status: string;
          updated_at: string;
          user_id: string | null;
          cms_content_problems: string[] | null;
          cms_live_content_of: Json | null;
          link_card_cms_version_counts: boolean | null;
        };
        ComputedFields:
          'cms_content_problems' | 'cms_live_content_of' | 'link_card_cms_version_counts';
        Insert: {
          content?: NonNullable<Json>;
          content_kind: string;
          created_at?: string;
          entry_key: string;
          id?: string;
          is_removal?: boolean;
          language_code?: string | null;
          market_code?: string | null;
          published_at?: string | null;
          show_from?: string | null;
          show_until?: string | null;
          status?: string;
          updated_at?: string;
          user_id?: string | null;
        };
        Update: {
          content?: NonNullable<Json>;
          content_kind?: string;
          created_at?: string;
          entry_key?: string;
          id?: string;
          is_removal?: boolean;
          language_code?: string | null;
          market_code?: string | null;
          published_at?: string | null;
          show_from?: string | null;
          show_until?: string | null;
          status?: string;
          updated_at?: string;
          user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'cms_versions_language_code_fkey';
            columns: ['language_code'];
            isOneToOne: false;
            referencedRelation: 'languages';
            referencedColumns: ['code'];
          },
          {
            foreignKeyName: 'cms_versions_market_code_fkey';
            columns: ['market_code'];
            isOneToOne: false;
            referencedRelation: 'markets';
            referencedColumns: ['country_code'];
          },
          {
            foreignKeyName: 'cms_versions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      comment_downvotes: {
        Row: {
          comment_id: string;
          created_at: string;
          id: string;
          is_counted: boolean;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          comment_id: string;
          created_at?: string;
          id?: string;
          is_counted: boolean;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          comment_id?: string;
          created_at?: string;
          id?: string;
          is_counted?: boolean;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'comment_downvotes_comment_id_fkey';
            columns: ['comment_id'];
            isOneToOne: false;
            referencedRelation: 'comments';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'comment_downvotes_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      comment_nudge_words: {
        Row: {
          created_at: string;
          id: string;
          language: string;
          phrase: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          language: string;
          phrase: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          language?: string;
          phrase?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'comment_nudge_words_language_fkey';
            columns: ['language'];
            isOneToOne: false;
            referencedRelation: 'languages';
            referencedColumns: ['code'];
          },
        ];
      };
      comment_reactions: {
        Row: {
          comment_id: string;
          created_at: string;
          id: string;
          kind: Database['public']['Enums']['reaction_kind'];
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          comment_id: string;
          created_at?: string;
          id?: string;
          kind: Database['public']['Enums']['reaction_kind'];
          updated_at?: string;
          user_id: string;
        };
        Update: {
          comment_id?: string;
          created_at?: string;
          id?: string;
          kind?: Database['public']['Enums']['reaction_kind'];
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'comment_reactions_comment_id_fkey';
            columns: ['comment_id'];
            isOneToOne: false;
            referencedRelation: 'comments';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'comment_reactions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      comments: {
        Row: {
          body: string;
          chapter_id: string;
          created_at: string;
          deleted_at: string | null;
          deleted_by: Database['public']['Enums']['comment_deleted_by'] | null;
          id: string;
          is_spoiler: boolean;
          paragraph_key: string | null;
          paragraph_number: number | null;
          parent_comment_id: string | null;
          quote_end_block: number | null;
          quote_end_key: string | null;
          quote_end_offset: number | null;
          quote_start_offset: number | null;
          quote_text: string | null;
          updated_at: string;
          user_id: string;
          comment_is_shown_to_caller: boolean | null;
          comment_quote_json: Json | null;
          comment_state_for_caller: string | null;
          open_downvote_case: undefined | null;
        };
        ComputedFields:
          | 'comment_is_shown_to_caller'
          | 'comment_quote_json'
          | 'comment_state_for_caller'
          | 'open_downvote_case';
        Insert: {
          body: string;
          chapter_id: string;
          created_at?: string;
          deleted_at?: string | null;
          deleted_by?: Database['public']['Enums']['comment_deleted_by'] | null;
          id?: string;
          is_spoiler?: boolean;
          paragraph_key?: string | null;
          paragraph_number?: number | null;
          parent_comment_id?: string | null;
          quote_end_block?: number | null;
          quote_end_key?: string | null;
          quote_end_offset?: number | null;
          quote_start_offset?: number | null;
          quote_text?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          body?: string;
          chapter_id?: string;
          created_at?: string;
          deleted_at?: string | null;
          deleted_by?: Database['public']['Enums']['comment_deleted_by'] | null;
          id?: string;
          is_spoiler?: boolean;
          paragraph_key?: string | null;
          paragraph_number?: number | null;
          parent_comment_id?: string | null;
          quote_end_block?: number | null;
          quote_end_key?: string | null;
          quote_end_offset?: number | null;
          quote_start_offset?: number | null;
          quote_text?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'comments_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'comments_parent_comment_id_fkey';
            columns: ['parent_comment_id'];
            isOneToOne: false;
            referencedRelation: 'comments';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'comments_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      compliance_log_entries: {
        Row: {
          action_taken: string | null;
          authority: string;
          completed_at: string | null;
          completed_by_user_id: string | null;
          content: string;
          created_at: string;
          entry_kind: Database['public']['Enums']['compliance_entry_kind'];
          id: string;
          received_at: string;
          reference: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          action_taken?: string | null;
          authority: string;
          completed_at?: string | null;
          completed_by_user_id?: string | null;
          content: string;
          created_at?: string;
          entry_kind: Database['public']['Enums']['compliance_entry_kind'];
          id?: string;
          received_at: string;
          reference?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          action_taken?: string | null;
          authority?: string;
          completed_at?: string | null;
          completed_by_user_id?: string | null;
          content?: string;
          created_at?: string;
          entry_kind?: Database['public']['Enums']['compliance_entry_kind'];
          id?: string;
          received_at?: string;
          reference?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'compliance_log_entries_completed_by_user_id_fkey';
            columns: ['completed_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'compliance_log_entries_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      confusable_characters: {
        Row: {
          created_at: string;
          id: string;
          prototype_text: string;
          source_text: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          prototype_text: string;
          source_text: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          prototype_text?: string;
          source_text?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      consents: {
        Row: {
          accepted_at: string;
          created_at: string;
          id: string;
          legal_document_version_id: string;
          method: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          accepted_at?: string;
          created_at?: string;
          id?: string;
          legal_document_version_id: string;
          method: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          accepted_at?: string;
          created_at?: string;
          id?: string;
          legal_document_version_id?: string;
          method?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'consents_legal_document_version_id_fkey';
            columns: ['legal_document_version_id'];
            isOneToOne: false;
            referencedRelation: 'legal_document_versions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'consents_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      contest_entries: {
        Row: {
          award: string | null;
          contest_id: string;
          created_at: string;
          disqualified_at: string | null;
          disqualified_by_user_id: string | null;
          entered_at: string;
          id: string;
          prize_parent_consent: boolean;
          prize_sent_at: string | null;
          statement_id: string | null;
          status: string;
          story_id: string;
          updated_at: string;
          user_id: string;
          withdrawn_at: string | null;
          contest_entry_counts: boolean | null;
        };
        ComputedFields: 'contest_entry_counts';
        Insert: {
          award?: string | null;
          contest_id: string;
          created_at?: string;
          disqualified_at?: string | null;
          disqualified_by_user_id?: string | null;
          entered_at?: string;
          id?: string;
          prize_parent_consent?: boolean;
          prize_sent_at?: string | null;
          statement_id?: string | null;
          status?: string;
          story_id: string;
          updated_at?: string;
          user_id: string;
          withdrawn_at?: string | null;
        };
        Update: {
          award?: string | null;
          contest_id?: string;
          created_at?: string;
          disqualified_at?: string | null;
          disqualified_by_user_id?: string | null;
          entered_at?: string;
          id?: string;
          prize_parent_consent?: boolean;
          prize_sent_at?: string | null;
          statement_id?: string | null;
          status?: string;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
          withdrawn_at?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'contest_entries_contest_id_fkey';
            columns: ['contest_id'];
            isOneToOne: false;
            referencedRelation: 'contests';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'contest_entries_disqualified_by_user_id_fkey';
            columns: ['disqualified_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'contest_entries_statement_id_fkey';
            columns: ['statement_id'];
            isOneToOne: false;
            referencedRelation: 'statements_of_reasons';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'contest_entries_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'contest_entries_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      contests: {
        Row: {
          age_groups: string[];
          created_at: string;
          entries_close_on: string | null;
          entries_open_on: string | null;
          id: string;
          judges: string;
          landing_page_id: string;
          language_codes: string[];
          market_codes: string[];
          name_en: string;
          name_ro: string;
          opened_at: string | null;
          prize_delivered_by: string;
          prize_en: string;
          prize_ro: string;
          results_on: string | null;
          results_published_at: string | null;
          rules_page_key: string | null;
          sponsor_name: string;
          updated_at: string;
          user_id: string | null;
          what_counts_en: string;
          what_counts_ro: string;
          word_limit: number | null;
          contest_detail_problems: string[] | null;
          contest_entries_have_closed: boolean | null;
          contest_landing_problems: string[] | null;
          contest_problems: string[] | null;
          contest_rules_are_published: boolean | null;
          contest_takes_entries_today: boolean | null;
          contest_writer_fits: boolean | null;
        };
        ComputedFields:
          | 'contest_detail_problems'
          | 'contest_entries_have_closed'
          | 'contest_landing_problems'
          | 'contest_problems'
          | 'contest_rules_are_published'
          | 'contest_takes_entries_today'
          | 'contest_writer_fits';
        Insert: {
          age_groups?: string[];
          created_at?: string;
          entries_close_on?: string | null;
          entries_open_on?: string | null;
          id?: string;
          judges?: string;
          landing_page_id: string;
          language_codes?: string[];
          market_codes?: string[];
          name_en?: string;
          name_ro?: string;
          opened_at?: string | null;
          prize_delivered_by?: string;
          prize_en?: string;
          prize_ro?: string;
          results_on?: string | null;
          results_published_at?: string | null;
          rules_page_key?: string | null;
          sponsor_name?: string;
          updated_at?: string;
          user_id?: string | null;
          what_counts_en?: string;
          what_counts_ro?: string;
          word_limit?: number | null;
        };
        Update: {
          age_groups?: string[];
          created_at?: string;
          entries_close_on?: string | null;
          entries_open_on?: string | null;
          id?: string;
          judges?: string;
          landing_page_id?: string;
          language_codes?: string[];
          market_codes?: string[];
          name_en?: string;
          name_ro?: string;
          opened_at?: string | null;
          prize_delivered_by?: string;
          prize_en?: string;
          prize_ro?: string;
          results_on?: string | null;
          results_published_at?: string | null;
          rules_page_key?: string | null;
          sponsor_name?: string;
          updated_at?: string;
          user_id?: string | null;
          what_counts_en?: string;
          what_counts_ro?: string;
          word_limit?: number | null;
        };
        Relationships: [
          {
            foreignKeyName: 'contests_landing_page_id_fkey';
            columns: ['landing_page_id'];
            isOneToOne: true;
            referencedRelation: 'landing_pages';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'contests_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      conversation_members: {
        Row: {
          conversation_id: string;
          created_at: string;
          deleted_at: string | null;
          id: string;
          last_read_at: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          conversation_id: string;
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          last_read_at?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          conversation_id?: string;
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          last_read_at?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'conversation_members_conversation_id_fkey';
            columns: ['conversation_id'];
            isOneToOne: false;
            referencedRelation: 'conversations';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'conversation_members_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      conversations: {
        Row: {
          accepted_at: string | null;
          created_at: string;
          id: string;
          last_message_at: string;
          recipient_user_id: string;
          said_no_thanks_at: string | null;
          status: Database['public']['Enums']['conversation_status'];
          updated_at: string;
          user_id: string;
          no_thanks_pause_ends: string | null;
        };
        ComputedFields: 'no_thanks_pause_ends';
        Insert: {
          accepted_at?: string | null;
          created_at?: string;
          id?: string;
          last_message_at?: string;
          recipient_user_id: string;
          said_no_thanks_at?: string | null;
          status?: Database['public']['Enums']['conversation_status'];
          updated_at?: string;
          user_id: string;
        };
        Update: {
          accepted_at?: string | null;
          created_at?: string;
          id?: string;
          last_message_at?: string;
          recipient_user_id?: string;
          said_no_thanks_at?: string | null;
          status?: Database['public']['Enums']['conversation_status'];
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'conversations_recipient_user_id_fkey';
            columns: ['recipient_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'conversations_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      copied_work_notes: {
        Row: {
          case_id: string;
          created_at: string;
          id: string;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          case_id: string;
          created_at?: string;
          id?: string;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          case_id?: string;
          created_at?: string;
          id?: string;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'copied_work_notes_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'copied_work_notes_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: true;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'copied_work_notes_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      country_age_rules: {
        Row: {
          confidence: string;
          country_code: string;
          created_at: string;
          date_checked: string;
          id: string;
          legal_basis: string;
          minimum_age: number;
          name: string;
          notes: string;
          parental_consent_below: number;
          region_code: string;
          region_name: string;
          signup_blocked_below: number | null;
          source: string;
          status: string;
          updated_at: string;
          age_rule_needs_review: boolean | null;
        };
        ComputedFields: 'age_rule_needs_review';
        Insert: {
          confidence?: string;
          country_code: string;
          created_at?: string;
          date_checked: string;
          id?: string;
          legal_basis?: string;
          minimum_age?: number;
          name: string;
          notes?: string;
          parental_consent_below?: number;
          region_code?: string;
          region_name?: string;
          signup_blocked_below?: number | null;
          source?: string;
          status?: string;
          updated_at?: string;
        };
        Update: {
          confidence?: string;
          country_code?: string;
          created_at?: string;
          date_checked?: string;
          id?: string;
          legal_basis?: string;
          minimum_age?: number;
          name?: string;
          notes?: string;
          parental_consent_below?: number;
          region_code?: string;
          region_name?: string;
          signup_blocked_below?: number | null;
          source?: string;
          status?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      customisation_change_requests: {
        Row: {
          created_at: string;
          due_at: string;
          id: string;
          item: string;
          outcome: string | null;
          reason: string;
          requested_by_user_id: string | null;
          resolved_at: string | null;
          space_id: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          due_at?: string;
          id?: string;
          item: string;
          outcome?: string | null;
          reason: string;
          requested_by_user_id?: string | null;
          resolved_at?: string | null;
          space_id?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          due_at?: string;
          id?: string;
          item?: string;
          outcome?: string | null;
          reason?: string;
          requested_by_user_id?: string | null;
          resolved_at?: string | null;
          space_id?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'customisation_change_requests_requested_by_user_id_fkey';
            columns: ['requested_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'customisation_change_requests_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'customisation_change_requests_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      daily_activity_totals: {
        Row: {
          active_members: number;
          activity_on: string;
          created_at: string;
          minutes_in_app: number;
          minutes_reading: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          active_members?: number;
          activity_on: string;
          created_at?: string;
          minutes_in_app?: number;
          minutes_reading?: number;
          updated_at?: string;
        };
        Update: {
          active_members?: number;
          activity_on?: string;
          created_at?: string;
          minutes_in_app?: number;
          minutes_reading?: number;
          updated_at?: string;
        };
        Relationships: [];
      };
      daily_metrics: {
        Row: {
          created_at: string;
          id: string;
          market: string;
          metric: string;
          metric_date: string;
          updated_at: string;
          value: number;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          market?: string;
          metric: string;
          metric_date: string;
          updated_at?: string;
          value: number;
        };
        Update: {
          created_at?: string;
          id?: string;
          market?: string;
          metric?: string;
          metric_date?: string;
          updated_at?: string;
          value?: number;
        };
        Relationships: [];
      };
      data_requests: {
        Row: {
          channel: Database['public']['Enums']['data_request_channel'];
          closed_at: string | null;
          copies_sent: NonNullable<Json>;
          created_at: string;
          created_by_user_id: string;
          due_on: string;
          extended_at: string | null;
          extended_to: string | null;
          extension_reason: string | null;
          goes_to_parent: boolean;
          handled_by_user_id: string;
          id: string;
          identity: Database['public']['Enums']['data_request_identity'];
          identity_answered_at: string | null;
          identity_asked_at: string | null;
          note: string;
          outcome: string | null;
          parent_check_token_hash: string | null;
          parent_copy_opened_at: string | null;
          parent_copy_sent_at: string | null;
          parent_copy_token_hash: string | null;
          received_on: string;
          reference: string;
          request_type: Database['public']['Enums']['data_request_type'];
          state: Database['public']['Enums']['data_request_state'];
          support_ticket_id: string | null;
          updated_at: string;
          user_id: string;
          data_request_deadline: string | null;
          data_request_json: Json | null;
          data_request_parent_copy_state: string | null;
          data_request_urgency: string | null;
        };
        ComputedFields:
          | 'data_request_deadline'
          | 'data_request_json'
          | 'data_request_parent_copy_state'
          | 'data_request_urgency';
        Insert: {
          channel: Database['public']['Enums']['data_request_channel'];
          closed_at?: string | null;
          copies_sent?: NonNullable<Json>;
          created_at?: string;
          created_by_user_id: string;
          due_on: string;
          extended_at?: string | null;
          extended_to?: string | null;
          extension_reason?: string | null;
          goes_to_parent?: boolean;
          handled_by_user_id: string;
          id?: string;
          identity: Database['public']['Enums']['data_request_identity'];
          identity_answered_at?: string | null;
          identity_asked_at?: string | null;
          note?: string;
          outcome?: string | null;
          parent_check_token_hash?: string | null;
          parent_copy_opened_at?: string | null;
          parent_copy_sent_at?: string | null;
          parent_copy_token_hash?: string | null;
          received_on: string;
          reference?: string;
          request_type: Database['public']['Enums']['data_request_type'];
          state?: Database['public']['Enums']['data_request_state'];
          support_ticket_id?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          channel?: Database['public']['Enums']['data_request_channel'];
          closed_at?: string | null;
          copies_sent?: NonNullable<Json>;
          created_at?: string;
          created_by_user_id?: string;
          due_on?: string;
          extended_at?: string | null;
          extended_to?: string | null;
          extension_reason?: string | null;
          goes_to_parent?: boolean;
          handled_by_user_id?: string;
          id?: string;
          identity?: Database['public']['Enums']['data_request_identity'];
          identity_answered_at?: string | null;
          identity_asked_at?: string | null;
          note?: string;
          outcome?: string | null;
          parent_check_token_hash?: string | null;
          parent_copy_opened_at?: string | null;
          parent_copy_sent_at?: string | null;
          parent_copy_token_hash?: string | null;
          received_on?: string;
          reference?: string;
          request_type?: Database['public']['Enums']['data_request_type'];
          state?: Database['public']['Enums']['data_request_state'];
          support_ticket_id?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'data_requests_created_by_user_id_fkey';
            columns: ['created_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'data_requests_handled_by_user_id_fkey';
            columns: ['handled_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'data_requests_support_ticket_id_fkey';
            columns: ['support_ticket_id'];
            isOneToOne: false;
            referencedRelation: 'support_tickets';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'data_requests_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      disposable_email_domains: {
        Row: {
          created_at: string;
          domain: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          domain: string;
        };
        Update: {
          created_at?: string;
          domain?: string;
        };
        Relationships: [];
      };
      email_outbox: {
        Row: {
          attempts: number;
          claimed_at: string | null;
          conversation_id: string | null;
          created_at: string;
          delivery: string;
          id: string;
          notification_ids: string[];
          send_after: string | null;
          sent_at: string | null;
          updated_at: string;
          user_id: string;
          appeal_outcome_email_items: Json | null;
          email_worker_items: Json | null;
          is_account_closed_email: boolean | null;
          message_email_items: Json | null;
          reversal_email_items: Json | null;
        };
        ComputedFields:
          | 'appeal_outcome_email_items'
          | 'email_worker_items'
          | 'is_account_closed_email'
          | 'message_email_items'
          | 'reversal_email_items';
        Insert: {
          attempts?: number;
          claimed_at?: string | null;
          conversation_id?: string | null;
          created_at?: string;
          delivery: string;
          id?: string;
          notification_ids: string[];
          send_after?: string | null;
          sent_at?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          attempts?: number;
          claimed_at?: string | null;
          conversation_id?: string | null;
          created_at?: string;
          delivery?: string;
          id?: string;
          notification_ids?: string[];
          send_after?: string | null;
          sent_at?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'email_outbox_conversation_id_fkey';
            columns: ['conversation_id'];
            isOneToOne: false;
            referencedRelation: 'conversations';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'email_outbox_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      email_unsubscribe_keys: {
        Row: {
          created_at: string;
          id: string;
          unsubscribe_key: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          unsubscribe_key?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          unsubscribe_key?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'email_unsubscribe_keys_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      exports: {
        Row: {
          chapter_ids: string[] | null;
          content_fingerprint: string | null;
          created_at: string;
          data_request_id: string | null;
          display_name: string | null;
          document_format: string;
          expires_at: string | null;
          file_name: string;
          file_size: number | null;
          id: string;
          include_chapters: boolean;
          include_data: boolean;
          include_plan: boolean;
          kind: Database['public']['Enums']['export_kind'];
          ready_at: string | null;
          state: Database['public']['Enums']['export_state'];
          story_count: number | null;
          story_id: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          chapter_ids?: string[] | null;
          content_fingerprint?: string | null;
          created_at?: string;
          data_request_id?: string | null;
          display_name?: string | null;
          document_format?: string;
          expires_at?: string | null;
          file_name: string;
          file_size?: number | null;
          id?: string;
          include_chapters?: boolean;
          include_data?: boolean;
          include_plan?: boolean;
          kind: Database['public']['Enums']['export_kind'];
          ready_at?: string | null;
          state?: Database['public']['Enums']['export_state'];
          story_count?: number | null;
          story_id?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          chapter_ids?: string[] | null;
          content_fingerprint?: string | null;
          created_at?: string;
          data_request_id?: string | null;
          display_name?: string | null;
          document_format?: string;
          expires_at?: string | null;
          file_name?: string;
          file_size?: number | null;
          id?: string;
          include_chapters?: boolean;
          include_data?: boolean;
          include_plan?: boolean;
          kind?: Database['public']['Enums']['export_kind'];
          ready_at?: string | null;
          state?: Database['public']['Enums']['export_state'];
          story_count?: number | null;
          story_id?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'exports_data_request_id_fkey';
            columns: ['data_request_id'];
            isOneToOne: false;
            referencedRelation: 'data_requests';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'exports_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'exports_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      feature_flags: {
        Row: {
          created_at: string;
          description: string;
          id: string;
          is_enabled: boolean;
          is_public: boolean;
          key: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          description: string;
          id?: string;
          is_enabled?: boolean;
          is_public?: boolean;
          key: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          description?: string;
          id?: string;
          is_enabled?: boolean;
          is_public?: boolean;
          key?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      featured_picks: {
        Row: {
          created_at: string;
          id: string;
          position: number;
          removed_at: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          position: number;
          removed_at?: string | null;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          position?: number;
          removed_at?: string | null;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'featured_picks_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'featured_picks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      finished_thanks: {
        Row: {
          created_at: string;
          id: string;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'finished_thanks_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'finished_thanks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      first_reader_answers: {
        Row: {
          body: string;
          chapter_id: string;
          chapter_place: NonNullable<Json>;
          copy_id: string;
          created_at: string;
          deleted_at: string | null;
          first_reader_id: string;
          id: string;
          question: string;
          question_number: number;
          sent_id: string;
          story_id: string;
          story_title: string;
          updated_at: string;
          user_id: string;
          writer_user_id: string;
          first_reader_answer_gone_at: string | null;
          first_reader_answer_state: string | null;
        };
        ComputedFields: 'first_reader_answer_gone_at' | 'first_reader_answer_state';
        Insert: {
          body: string;
          chapter_id: string;
          chapter_place: NonNullable<Json>;
          copy_id: string;
          created_at?: string;
          deleted_at?: string | null;
          first_reader_id: string;
          id?: string;
          question: string;
          question_number: number;
          sent_id: string;
          story_id: string;
          story_title: string;
          updated_at?: string;
          user_id: string;
          writer_user_id: string;
        };
        Update: {
          body?: string;
          chapter_id?: string;
          chapter_place?: NonNullable<Json>;
          copy_id?: string;
          created_at?: string;
          deleted_at?: string | null;
          first_reader_id?: string;
          id?: string;
          question?: string;
          question_number?: number;
          sent_id?: string;
          story_id?: string;
          story_title?: string;
          updated_at?: string;
          user_id?: string;
          writer_user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'first_reader_answers_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'first_reader_answers_writer_user_id_fkey';
            columns: ['writer_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      first_reader_copies: {
        Row: {
          body: string;
          chapter_id: string;
          chapter_place: NonNullable<Json>;
          chapter_title: string;
          created_at: string;
          ended_at: string | null;
          id: string;
          language_code: string;
          layout: string;
          pictures_left_out: boolean;
          poem_alignment: string;
          questions: string[];
          rating: Database['public']['Enums']['story_rating'];
          show_line_numbers: boolean;
          story_id: string;
          story_title: string;
          text_removed_at: string | null;
          updated_at: string;
          user_id: string;
          first_reader_copy_json: Json | null;
          shared_draft_people_count: number | null;
        };
        ComputedFields: 'first_reader_copy_json' | 'shared_draft_people_count';
        Insert: {
          body: string;
          chapter_id: string;
          chapter_place: NonNullable<Json>;
          chapter_title?: string;
          created_at?: string;
          ended_at?: string | null;
          id?: string;
          language_code: string;
          layout: string;
          pictures_left_out?: boolean;
          poem_alignment: string;
          questions: string[];
          rating: Database['public']['Enums']['story_rating'];
          show_line_numbers: boolean;
          story_id: string;
          story_title: string;
          text_removed_at?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          body?: string;
          chapter_id?: string;
          chapter_place?: NonNullable<Json>;
          chapter_title?: string;
          created_at?: string;
          ended_at?: string | null;
          id?: string;
          language_code?: string;
          layout?: string;
          pictures_left_out?: boolean;
          poem_alignment?: string;
          questions?: string[];
          rating?: Database['public']['Enums']['story_rating'];
          show_line_numbers?: boolean;
          story_id?: string;
          story_title?: string;
          text_removed_at?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'first_reader_copies_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      first_readers: {
        Row: {
          agreed_at: string | null;
          answered_at: string | null;
          answered_copy_id: string | null;
          chapter_id: string;
          closed_at: string | null;
          created_at: string;
          declined_at: string | null;
          id: string;
          reader_user_id: string;
          removed_at: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
          first_reader_access: string | null;
          notify_first_reader: undefined | null;
        };
        ComputedFields: 'first_reader_access' | 'notify_first_reader';
        Insert: {
          agreed_at?: string | null;
          answered_at?: string | null;
          answered_copy_id?: string | null;
          chapter_id: string;
          closed_at?: string | null;
          created_at?: string;
          declined_at?: string | null;
          id?: string;
          reader_user_id: string;
          removed_at?: string | null;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          agreed_at?: string | null;
          answered_at?: string | null;
          answered_copy_id?: string | null;
          chapter_id?: string;
          closed_at?: string | null;
          created_at?: string;
          declined_at?: string | null;
          id?: string;
          reader_user_id?: string;
          removed_at?: string | null;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'first_readers_reader_user_id_fkey';
            columns: ['reader_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'first_readers_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      follows_series: {
        Row: {
          created_at: string;
          id: string;
          series_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          series_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          series_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'follows_series_series_id_fkey';
            columns: ['series_id'];
            isOneToOne: false;
            referencedRelation: 'story_series';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'follows_series_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      follows_stories: {
        Row: {
          created_at: string;
          id: string;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'follows_stories_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'follows_stories_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      follows_users: {
        Row: {
          created_at: string;
          followed_user_id: string;
          id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          followed_user_id: string;
          id?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          followed_user_id?: string;
          id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'follows_users_followed_user_id_fkey';
            columns: ['followed_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'follows_users_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      forum_names: {
        Row: {
          created_at: string;
          description: string;
          forum_id: string;
          id: string;
          language_code: string;
          name: string;
          posting_hint: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          description?: string;
          forum_id: string;
          id?: string;
          language_code: string;
          name: string;
          posting_hint?: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          description?: string;
          forum_id?: string;
          id?: string;
          language_code?: string;
          name?: string;
          posting_hint?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'forum_names_forum_id_fkey';
            columns: ['forum_id'];
            isOneToOne: false;
            referencedRelation: 'forums';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_names_language_code_fkey';
            columns: ['language_code'];
            isOneToOne: false;
            referencedRelation: 'languages';
            referencedColumns: ['code'];
          },
        ];
      };
      forum_post_revisions: {
        Row: {
          body: string;
          created_at: string;
          id: string;
          post_id: string;
          title: string | null;
          updated_at: string;
          user_id: string;
          written_at: string;
        };
        ComputedFields: never;
        Insert: {
          body: string;
          created_at?: string;
          id?: string;
          post_id: string;
          title?: string | null;
          updated_at?: string;
          user_id: string;
          written_at: string;
        };
        Update: {
          body?: string;
          created_at?: string;
          id?: string;
          post_id?: string;
          title?: string | null;
          updated_at?: string;
          user_id?: string;
          written_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'forum_post_revisions_post_id_fkey';
            columns: ['post_id'];
            isOneToOne: false;
            referencedRelation: 'forum_posts';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_post_revisions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      forum_post_votes: {
        Row: {
          created_at: string;
          id: string;
          is_counted: boolean;
          is_upvote: boolean;
          post_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          is_counted: boolean;
          is_upvote: boolean;
          post_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          is_counted?: boolean;
          is_upvote?: boolean;
          post_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'forum_post_votes_post_id_fkey';
            columns: ['post_id'];
            isOneToOne: false;
            referencedRelation: 'forum_posts';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_post_votes_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      forum_posts: {
        Row: {
          body: string;
          created_at: string;
          deleted_at: string | null;
          edited_at: string | null;
          id: string;
          moved_from_thread_id: string | null;
          post_number: number;
          quoted_post_ids: string[];
          thread_id: string;
          updated_at: string;
          user_id: string;
          forum_post_is_space_hidden: boolean | null;
          forum_post_state_for_caller: string | null;
          open_forum_post_downvote_case: undefined | null;
          space_of_post: {
            age_group: Database['public']['Enums']['space_age_group'];
            archived_at: string | null;
            banner: Database['public']['Enums']['space_banner'];
            banner_picture_id: string | null;
            class_grade: number | null;
            class_points_on: boolean;
            created_at: string;
            crest_picture_id: string | null;
            deleted_at: string | null;
            description: string;
            handover_offered_at: string | null;
            handover_to_user_id: string | null;
            icon: string;
            id: string;
            joining: Database['public']['Enums']['space_joining'];
            kind: Database['public']['Enums']['space_kind'];
            locks_at: string | null;
            logo_picture_id: string | null;
            name: string;
            name_key: string;
            posting: Database['public']['Enums']['space_posting'];
            readers: Database['public']['Enums']['space_readers'];
            rules: string;
            school_name: string | null;
            slug: string;
            updated_at: string;
            user_id: string;
            welcome_note: string | null;
          } | null;
        };
        ComputedFields:
          | 'forum_post_is_space_hidden'
          | 'forum_post_state_for_caller'
          | 'open_forum_post_downvote_case'
          | 'space_of_post';
        Insert: {
          body: string;
          created_at?: string;
          deleted_at?: string | null;
          edited_at?: string | null;
          id?: string;
          moved_from_thread_id?: string | null;
          post_number: number;
          quoted_post_ids?: string[];
          thread_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          body?: string;
          created_at?: string;
          deleted_at?: string | null;
          edited_at?: string | null;
          id?: string;
          moved_from_thread_id?: string | null;
          post_number?: number;
          quoted_post_ids?: string[];
          thread_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'forum_posts_moved_from_thread_id_fkey';
            columns: ['moved_from_thread_id'];
            isOneToOne: false;
            referencedRelation: 'forum_threads';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_posts_thread_id_fkey';
            columns: ['thread_id'];
            isOneToOne: false;
            referencedRelation: 'forum_threads';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_posts_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      forum_read_marks: {
        Row: {
          created_at: string;
          forum_id: string | null;
          id: string;
          marked_at: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          forum_id?: string | null;
          id?: string;
          marked_at?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          forum_id?: string | null;
          id?: string;
          marked_at?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'forum_read_marks_forum_id_fkey';
            columns: ['forum_id'];
            isOneToOne: false;
            referencedRelation: 'forums';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_read_marks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      forum_thread_follows: {
        Row: {
          created_at: string;
          id: string;
          thread_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          thread_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          thread_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'forum_thread_follows_thread_id_fkey';
            columns: ['thread_id'];
            isOneToOne: false;
            referencedRelation: 'forum_threads';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_thread_follows_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      forum_thread_reads: {
        Row: {
          created_at: string;
          id: string;
          last_read_post_number: number;
          read_at: string;
          thread_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          last_read_post_number?: number;
          read_at?: string;
          thread_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          last_read_post_number?: number;
          read_at?: string;
          thread_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'forum_thread_reads_thread_id_fkey';
            columns: ['thread_id'];
            isOneToOne: false;
            referencedRelation: 'forum_threads';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_thread_reads_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      forum_thread_views: {
        Row: {
          thread_id: string;
          total: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          thread_id: string;
          total?: number;
          updated_at?: string;
        };
        Update: {
          thread_id?: string;
          total?: number;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'forum_thread_views_thread_id_fkey';
            columns: ['thread_id'];
            isOneToOne: true;
            referencedRelation: 'forum_threads';
            referencedColumns: ['id'];
          },
        ];
      };
      forum_threads: {
        Row: {
          answer_post_id: string | null;
          bumped_at: string;
          continues_in_thread_id: string | null;
          created_at: string;
          deleted_at: string | null;
          due_at: string | null;
          forum_id: string;
          id: string;
          is_sticky: boolean;
          last_post_at: string;
          last_post_number: number;
          lock_reason: string | null;
          locked_at: string | null;
          locked_by_user_id: string | null;
          thread_number: number;
          title: string;
          updated_at: string;
          user_id: string;
          forum_answer_post: {
            body: string;
            created_at: string;
            deleted_at: string | null;
            edited_at: string | null;
            id: string;
            moved_from_thread_id: string | null;
            post_number: number;
            quoted_post_ids: string[];
            thread_id: string;
            updated_at: string;
            user_id: string;
          } | null;
          forum_first_unread_post: number | null;
          forum_thread_header_json: Json | null;
          forum_thread_is_shown: boolean | null;
          forum_thread_summary_json: Json | null;
          forum_unread_post_count: number | null;
        };
        ComputedFields:
          | 'forum_answer_post'
          | 'forum_first_unread_post'
          | 'forum_thread_header_json'
          | 'forum_thread_is_shown'
          | 'forum_thread_summary_json'
          | 'forum_unread_post_count';
        Insert: {
          answer_post_id?: string | null;
          bumped_at?: string;
          continues_in_thread_id?: string | null;
          created_at?: string;
          deleted_at?: string | null;
          due_at?: string | null;
          forum_id: string;
          id?: string;
          is_sticky?: boolean;
          last_post_at?: string;
          last_post_number?: number;
          lock_reason?: string | null;
          locked_at?: string | null;
          locked_by_user_id?: string | null;
          thread_number?: never;
          title: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          answer_post_id?: string | null;
          bumped_at?: string;
          continues_in_thread_id?: string | null;
          created_at?: string;
          deleted_at?: string | null;
          due_at?: string | null;
          forum_id?: string;
          id?: string;
          is_sticky?: boolean;
          last_post_at?: string;
          last_post_number?: number;
          lock_reason?: string | null;
          locked_at?: string | null;
          locked_by_user_id?: string | null;
          thread_number?: never;
          title?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'forum_threads_answer_post_id_fkey';
            columns: ['answer_post_id'];
            isOneToOne: false;
            referencedRelation: 'forum_posts';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_threads_continues_in_thread_id_fkey';
            columns: ['continues_in_thread_id'];
            isOneToOne: false;
            referencedRelation: 'forum_threads';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_threads_forum_id_fkey';
            columns: ['forum_id'];
            isOneToOne: false;
            referencedRelation: 'forums';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_threads_locked_by_user_id_fkey';
            columns: ['locked_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forum_threads_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      forums: {
        Row: {
          accent: Database['public']['Enums']['forum_accent'];
          created_at: string;
          deleted_at: string | null;
          icon: string;
          id: string;
          is_pinned: boolean;
          level: number;
          parent_id: string | null;
          position: number;
          post_word_limit: number | null;
          rules_thread_id: string | null;
          slug: string;
          space_id: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          accent?: Database['public']['Enums']['forum_accent'];
          created_at?: string;
          deleted_at?: string | null;
          icon?: string;
          id?: string;
          is_pinned?: boolean;
          level?: number;
          parent_id?: string | null;
          position?: number;
          post_word_limit?: number | null;
          rules_thread_id?: string | null;
          slug: string;
          space_id?: string | null;
          updated_at?: string;
        };
        Update: {
          accent?: Database['public']['Enums']['forum_accent'];
          created_at?: string;
          deleted_at?: string | null;
          icon?: string;
          id?: string;
          is_pinned?: boolean;
          level?: number;
          parent_id?: string | null;
          position?: number;
          post_word_limit?: number | null;
          rules_thread_id?: string | null;
          slug?: string;
          space_id?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'forums_parent_id_fkey';
            columns: ['parent_id'];
            isOneToOne: false;
            referencedRelation: 'forums';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forums_rules_thread_id_fkey';
            columns: ['rules_thread_id'];
            isOneToOne: false;
            referencedRelation: 'forum_threads';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'forums_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: true;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
        ];
      };
      genres: {
        Row: {
          created_at: string;
          group_key: string;
          id: string;
          minimum_rating: Database['public']['Enums']['story_rating'];
          name_en: string;
          name_ro: string;
          names: NonNullable<Json>;
          position: number;
          slug: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          group_key: string;
          id?: string;
          minimum_rating?: Database['public']['Enums']['story_rating'];
          name_en: string;
          name_ro: string;
          names?: NonNullable<Json>;
          position: number;
          slug: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          group_key?: string;
          id?: string;
          minimum_rating?: Database['public']['Enums']['story_rating'];
          name_en?: string;
          name_ro?: string;
          names?: NonNullable<Json>;
          position?: number;
          slug?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      guess_game_picks: {
        Row: {
          chapter_id: string;
          created_at: string;
          id: string;
          paragraph_key: string;
          story_id: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          created_at?: string;
          id?: string;
          paragraph_key: string;
          story_id: string;
          user_id: string;
        };
        Update: {
          chapter_id?: string;
          created_at?: string;
          id?: string;
          paragraph_key?: string;
          story_id?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'guess_game_picks_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'guess_game_picks_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'guess_game_picks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      guide_reviews: {
        Row: {
          created_at: string;
          note_text: string | null;
          reviewed_at: string | null;
          reviewer_user_id: string | null;
          state: string;
          updated_at: string;
          user_id: string;
          version_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          note_text?: string | null;
          reviewed_at?: string | null;
          reviewer_user_id?: string | null;
          state?: string;
          updated_at?: string;
          user_id: string;
          version_id: string;
        };
        Update: {
          created_at?: string;
          note_text?: string | null;
          reviewed_at?: string | null;
          reviewer_user_id?: string | null;
          state?: string;
          updated_at?: string;
          user_id?: string;
          version_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'guide_reviews_reviewer_user_id_fkey';
            columns: ['reviewer_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'guide_reviews_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'guide_reviews_version_id_fkey';
            columns: ['version_id'];
            isOneToOne: true;
            referencedRelation: 'cms_versions';
            referencedColumns: ['id'];
          },
        ];
      };
      help_groups: {
        Row: {
          key: string;
          names: NonNullable<Json>;
          place: number;
        };
        ComputedFields: never;
        Insert: {
          key: string;
          names: NonNullable<Json>;
          place: number;
        };
        Update: {
          key?: string;
          names?: NonNullable<Json>;
          place?: number;
        };
        Relationships: [];
      };
      help_page_places: {
        Row: {
          entry_key: string;
          group_key: string;
          note_place: number | null;
          place: number;
        };
        ComputedFields: never;
        Insert: {
          entry_key: string;
          group_key: string;
          note_place?: number | null;
          place?: number;
        };
        Update: {
          entry_key?: string;
          group_key?: string;
          note_place?: number | null;
          place?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'help_page_places_group_key_fkey';
            columns: ['group_key'];
            isOneToOne: false;
            referencedRelation: 'help_groups';
            referencedColumns: ['key'];
          },
        ];
      };
      historical_document_acceptances: {
        Row: {
          accepted_at: string;
          created_at: string;
          id: string;
          locale: string;
          shown_text: string;
          text_version: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          accepted_at?: string;
          created_at?: string;
          id?: string;
          locale: string;
          shown_text: string;
          text_version: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          accepted_at?: string;
          created_at?: string;
          id?: string;
          locale?: string;
          shown_text?: string;
          text_version?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'historical_document_acceptances_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      home_comment_picks: {
        Row: {
          agreed_at: string | null;
          comment_id: string;
          created_at: string;
          declined_at: string | null;
          deleted_at: string | null;
          id: string;
          picked_by_user_id: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          agreed_at?: string | null;
          comment_id: string;
          created_at?: string;
          declined_at?: string | null;
          deleted_at?: string | null;
          id?: string;
          picked_by_user_id?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          agreed_at?: string | null;
          comment_id?: string;
          created_at?: string;
          declined_at?: string | null;
          deleted_at?: string | null;
          id?: string;
          picked_by_user_id?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'home_comment_picks_comment_id_fkey';
            columns: ['comment_id'];
            isOneToOne: false;
            referencedRelation: 'comments';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'home_comment_picks_picked_by_user_id_fkey';
            columns: ['picked_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'home_comment_picks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      house_ads: {
        Row: {
          archived_at: string | null;
          created_at: string;
          ends_on: string;
          id: string;
          link_path: string;
          slot_key: string | null;
          starts_on: string;
          text_en: string;
          text_ro: string;
          title_en: string;
          title_ro: string;
          updated_at: string;
          user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          archived_at?: string | null;
          created_at?: string;
          ends_on: string;
          id?: string;
          link_path: string;
          slot_key?: string | null;
          starts_on: string;
          text_en?: string;
          text_ro?: string;
          title_en: string;
          title_ro: string;
          updated_at?: string;
          user_id?: string | null;
        };
        Update: {
          archived_at?: string | null;
          created_at?: string;
          ends_on?: string;
          id?: string;
          link_path?: string;
          slot_key?: string | null;
          starts_on?: string;
          text_en?: string;
          text_ro?: string;
          title_en?: string;
          title_ro?: string;
          updated_at?: string;
          user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'house_ads_slot_key_fkey';
            columns: ['slot_key'];
            isOneToOne: false;
            referencedRelation: 'ad_slots';
            referencedColumns: ['slot_key'];
          },
          {
            foreignKeyName: 'house_ads_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      identity_link_requests: {
        Row: {
          created_at: string;
          expires_at: string;
          id: string;
          provider: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          expires_at?: string;
          id?: string;
          provider: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          expires_at?: string;
          id?: string;
          provider?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'identity_link_requests_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      interface_text_overrides: {
        Row: {
          created_at: string;
          id: string;
          is_reset: boolean;
          locale: string;
          published_at: string | null;
          show_from: string | null;
          status: string;
          text: string;
          text_key: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          is_reset?: boolean;
          locale: string;
          published_at?: string | null;
          show_from?: string | null;
          status?: string;
          text?: string;
          text_key: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          is_reset?: boolean;
          locale?: string;
          published_at?: string | null;
          show_from?: string | null;
          status?: string;
          text?: string;
          text_key?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'interface_text_overrides_locale_fkey';
            columns: ['locale'];
            isOneToOne: false;
            referencedRelation: 'languages';
            referencedColumns: ['code'];
          },
          {
            foreignKeyName: 'interface_text_overrides_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      invites: {
        Row: {
          code_hash: string;
          created_at: string;
          expires_at: string;
          id: string;
          link_code: string | null;
          max_uses: number;
          note: string | null;
          purpose: string;
          revoked_at: string | null;
          space_id: string | null;
          updated_at: string;
          use_count: number;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          code_hash: string;
          created_at?: string;
          expires_at?: string;
          id?: string;
          link_code?: string | null;
          max_uses?: number;
          note?: string | null;
          purpose?: string;
          revoked_at?: string | null;
          space_id?: string | null;
          updated_at?: string;
          use_count?: number;
          user_id: string;
        };
        Update: {
          code_hash?: string;
          created_at?: string;
          expires_at?: string;
          id?: string;
          link_code?: string | null;
          max_uses?: number;
          note?: string | null;
          purpose?: string;
          revoked_at?: string | null;
          space_id?: string | null;
          updated_at?: string;
          use_count?: number;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'invites_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'invites_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      jobs: {
        Row: {
          created_at: string;
          id: string;
          kind: string;
          payload: NonNullable<Json>;
          processed_at: string | null;
          run_after: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          kind: string;
          payload?: NonNullable<Json>;
          processed_at?: string | null;
          run_after?: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          kind?: string;
          payload?: NonNullable<Json>;
          processed_at?: string | null;
          run_after?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      join_prompt_promotions: {
        Row: {
          created_at: string;
          ends_at: string | null;
          id: string;
          language_code: string;
          placement: string;
          shows_from: string;
          updated_at: string;
          words: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          ends_at?: string | null;
          id?: string;
          language_code: string;
          placement?: string;
          shows_from?: string;
          updated_at?: string;
          words: string;
        };
        Update: {
          created_at?: string;
          ends_at?: string | null;
          id?: string;
          language_code?: string;
          placement?: string;
          shows_from?: string;
          updated_at?: string;
          words?: string;
        };
        Relationships: [];
      };
      joined_tag_stories: {
        Row: {
          created_at: string;
          had_both: boolean;
          joined_tag_id: string;
          story_id: string;
          tagged_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          had_both: boolean;
          joined_tag_id: string;
          story_id: string;
          tagged_at: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          had_both?: boolean;
          joined_tag_id?: string;
          story_id?: string;
          tagged_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'joined_tag_stories_joined_tag_id_fkey';
            columns: ['joined_tag_id'];
            isOneToOne: false;
            referencedRelation: 'joined_tags';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'joined_tag_stories_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'joined_tag_stories_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      joined_tags: {
        Row: {
          created_at: string;
          id: string;
          kept_names: NonNullable<Json>;
          name: string;
          normalised_name: string;
          old_names: NonNullable<Json>;
          old_tag: NonNullable<Json>;
          tag_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          kept_names?: NonNullable<Json>;
          name: string;
          normalised_name: string;
          old_names?: NonNullable<Json>;
          old_tag: NonNullable<Json>;
          tag_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          kept_names?: NonNullable<Json>;
          name?: string;
          normalised_name?: string;
          old_names?: NonNullable<Json>;
          old_tag?: NonNullable<Json>;
          tag_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'joined_tags_tag_id_fkey';
            columns: ['tag_id'];
            isOneToOne: false;
            referencedRelation: 'tags';
            referencedColumns: ['id'];
          },
        ];
      };
      kept_sketches: {
        Row: {
          body: string;
          created_at: string;
          id: string;
          layout: string;
          title: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          body?: string;
          created_at?: string;
          id?: string;
          layout?: string;
          title?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          body?: string;
          created_at?: string;
          id?: string;
          layout?: string;
          title?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'kept_sketches_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      landing_page_reminders: {
        Row: {
          created_at: string;
          id: string;
          notified_at: string | null;
          page_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          notified_at?: string | null;
          page_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          notified_at?: string | null;
          page_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'landing_page_reminders_page_id_fkey';
            columns: ['page_id'];
            isOneToOne: false;
            referencedRelation: 'landing_pages';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'landing_page_reminders_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      landing_page_versions: {
        Row: {
          content: NonNullable<Json>;
          created_at: string;
          id: string;
          languages: string[];
          page_id: string;
          published_at: string | null;
          show_from: string | null;
          status: string;
          take_down_on: string | null;
          updated_at: string;
          user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          content?: NonNullable<Json>;
          created_at?: string;
          id?: string;
          languages?: string[];
          page_id: string;
          published_at?: string | null;
          show_from?: string | null;
          status?: string;
          take_down_on?: string | null;
          updated_at?: string;
          user_id?: string | null;
        };
        Update: {
          content?: NonNullable<Json>;
          created_at?: string;
          id?: string;
          languages?: string[];
          page_id?: string;
          published_at?: string | null;
          show_from?: string | null;
          status?: string;
          take_down_on?: string | null;
          updated_at?: string;
          user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'landing_page_versions_page_id_fkey';
            columns: ['page_id'];
            isOneToOne: false;
            referencedRelation: 'landing_pages';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'landing_page_versions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      landing_pages: {
        Row: {
          archived_at: string | null;
          created_at: string;
          id: string;
          page_type: string;
          slug: string;
          updated_at: string;
          user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          archived_at?: string | null;
          created_at?: string;
          id?: string;
          page_type: string;
          slug: string;
          updated_at?: string;
          user_id?: string | null;
        };
        Update: {
          archived_at?: string | null;
          created_at?: string;
          id?: string;
          page_type?: string;
          slug?: string;
          updated_at?: string;
          user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'landing_pages_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      languages: {
        Row: {
          are_report_texts_checked: boolean;
          code: string;
          created_at: string;
          id: string;
          is_interface: boolean;
          reader_countries: string[];
          status: Database['public']['Enums']['language_status'];
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          are_report_texts_checked?: boolean;
          code: string;
          created_at?: string;
          id?: string;
          is_interface?: boolean;
          reader_countries?: string[];
          status?: Database['public']['Enums']['language_status'];
          updated_at?: string;
        };
        Update: {
          are_report_texts_checked?: boolean;
          code?: string;
          created_at?: string;
          id?: string;
          is_interface?: boolean;
          reader_countries?: string[];
          status?: Database['public']['Enums']['language_status'];
          updated_at?: string;
        };
        Relationships: [];
      };
      learning_path_progress: {
        Row: {
          created_at: string;
          day_number: number;
          id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          day_number: number;
          id?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          day_number?: number;
          id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'learning_path_progress_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      learning_path_steps: {
        Row: {
          created_at: string;
          day_number: number;
          id: string;
          lesson_en: string;
          lesson_ro: string;
          task_en: string;
          task_ro: string;
          title_en: string;
          title_ro: string;
          updated_at: string;
          updated_by_user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          day_number: number;
          id?: string;
          lesson_en: string;
          lesson_ro: string;
          task_en: string;
          task_ro: string;
          title_en: string;
          title_ro: string;
          updated_at?: string;
          updated_by_user_id?: string | null;
        };
        Update: {
          created_at?: string;
          day_number?: number;
          id?: string;
          lesson_en?: string;
          lesson_ro?: string;
          task_en?: string;
          task_ro?: string;
          title_en?: string;
          title_ro?: string;
          updated_at?: string;
          updated_by_user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'learning_path_steps_updated_by_user_id_fkey';
            columns: ['updated_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      legal_document_versions: {
        Row: {
          body_markdown: string;
          change_summary: string | null;
          created_at: string;
          document_id: string;
          id: string;
          is_lawyer_reviewed: boolean;
          is_material: boolean;
          language: string;
          published_at: string;
          title: string;
          updated_at: string;
          version_label: string;
        };
        ComputedFields: never;
        Insert: {
          body_markdown: string;
          change_summary?: string | null;
          created_at?: string;
          document_id: string;
          id?: string;
          is_lawyer_reviewed?: boolean;
          is_material?: boolean;
          language: string;
          published_at: string;
          title: string;
          updated_at?: string;
          version_label: string;
        };
        Update: {
          body_markdown?: string;
          change_summary?: string | null;
          created_at?: string;
          document_id?: string;
          id?: string;
          is_lawyer_reviewed?: boolean;
          is_material?: boolean;
          language?: string;
          published_at?: string;
          title?: string;
          updated_at?: string;
          version_label?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'legal_document_versions_document_id_fkey';
            columns: ['document_id'];
            isOneToOne: false;
            referencedRelation: 'legal_documents';
            referencedColumns: ['id'];
          },
        ];
      };
      legal_documents: {
        Row: {
          created_at: string;
          id: string;
          needs_acceptance: boolean;
          slug: string;
          sort_order: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          needs_acceptance?: boolean;
          slug: string;
          sort_order: number;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          needs_acceptance?: boolean;
          slug?: string;
          sort_order?: number;
          updated_at?: string;
        };
        Relationships: [];
      };
      library_entries: {
        Row: {
          created_at: string;
          id: string;
          shelf: Database['public']['Enums']['library_shelf'];
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          shelf: Database['public']['Enums']['library_shelf'];
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          shelf?: Database['public']['Enums']['library_shelf'];
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'library_entries_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'library_entries_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      link_card_files_to_delete: {
        Row: {
          created_at: string;
          file_name: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          file_name: string;
        };
        Update: {
          created_at?: string;
          file_name?: string;
        };
        Relationships: [];
      };
      link_cards: {
        Row: {
          alt_text: string | null;
          claimed_at: string | null;
          cover_path: string | null;
          created_at: string;
          draw_failures: number;
          drawn_at: string | null;
          drawn_version: string | null;
          file_path: string | null;
          id: string;
          previous_file_path: string | null;
          replaced_at: string | null;
          stale: boolean;
          subject_id: string;
          subject_kind: string;
          updated_at: string;
          link_card_cover_is_outdated: boolean | null;
          link_card_lacks_book: boolean | null;
        };
        ComputedFields: 'link_card_cover_is_outdated' | 'link_card_lacks_book';
        Insert: {
          alt_text?: string | null;
          claimed_at?: string | null;
          cover_path?: string | null;
          created_at?: string;
          draw_failures?: number;
          drawn_at?: string | null;
          drawn_version?: string | null;
          file_path?: string | null;
          id?: string;
          previous_file_path?: string | null;
          replaced_at?: string | null;
          stale?: boolean;
          subject_id: string;
          subject_kind: string;
          updated_at?: string;
        };
        Update: {
          alt_text?: string | null;
          claimed_at?: string | null;
          cover_path?: string | null;
          created_at?: string;
          draw_failures?: number;
          drawn_at?: string | null;
          drawn_version?: string | null;
          file_path?: string | null;
          id?: string;
          previous_file_path?: string | null;
          replaced_at?: string | null;
          stale?: boolean;
          subject_id?: string;
          subject_kind?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      list_page_backgrounds: {
        Row: {
          category_id: string | null;
          created_at: string;
          id: string;
          market_country: string | null;
          palette: string;
          tag_id: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          category_id?: string | null;
          created_at?: string;
          id?: string;
          market_country?: string | null;
          palette: string;
          tag_id?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          category_id?: string | null;
          created_at?: string;
          id?: string;
          market_country?: string | null;
          palette?: string;
          tag_id?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'list_page_backgrounds_category_id_fkey';
            columns: ['category_id'];
            isOneToOne: false;
            referencedRelation: 'categories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'list_page_backgrounds_tag_id_fkey';
            columns: ['tag_id'];
            isOneToOne: false;
            referencedRelation: 'tags';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'list_page_backgrounds_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      list_page_lines: {
        Row: {
          category_id: string | null;
          created_at: string;
          id: string;
          language: string;
          line: string;
          tag_id: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          category_id?: string | null;
          created_at?: string;
          id?: string;
          language: string;
          line: string;
          tag_id?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          category_id?: string | null;
          created_at?: string;
          id?: string;
          language?: string;
          line?: string;
          tag_id?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'list_page_lines_category_id_fkey';
            columns: ['category_id'];
            isOneToOne: false;
            referencedRelation: 'categories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'list_page_lines_language_fkey';
            columns: ['language'];
            isOneToOne: false;
            referencedRelation: 'languages';
            referencedColumns: ['code'];
          },
          {
            foreignKeyName: 'list_page_lines_tag_id_fkey';
            columns: ['tag_id'];
            isOneToOne: false;
            referencedRelation: 'tags';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'list_page_lines_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      live_session_reminders: {
        Row: {
          created_at: string;
          id: string;
          notified_at: string | null;
          session_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          notified_at?: string | null;
          session_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          notified_at?: string | null;
          session_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'live_session_reminders_session_id_fkey';
            columns: ['session_id'];
            isOneToOne: false;
            referencedRelation: 'live_sessions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'live_session_reminders_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      live_sessions: {
        Row: {
          created_at: string;
          deleted_at: string | null;
          id: string;
          language_code: string;
          link_url: string | null;
          place_en: string;
          place_ro: string;
          rating: Database['public']['Enums']['story_rating'];
          starts_at: string;
          title_en: string;
          title_ro: string;
          updated_at: string;
          updated_by_user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          language_code: string;
          link_url?: string | null;
          place_en: string;
          place_ro: string;
          rating?: Database['public']['Enums']['story_rating'];
          starts_at: string;
          title_en: string;
          title_ro: string;
          updated_at?: string;
          updated_by_user_id?: string | null;
        };
        Update: {
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          language_code?: string;
          link_url?: string | null;
          place_en?: string;
          place_ro?: string;
          rating?: Database['public']['Enums']['story_rating'];
          starts_at?: string;
          title_en?: string;
          title_ro?: string;
          updated_at?: string;
          updated_by_user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'live_sessions_updated_by_user_id_fkey';
            columns: ['updated_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      manual_age_checks: {
        Row: {
          created_at: string;
          decided_at: string | null;
          decision_reason: string | null;
          guardian_confirmed: boolean;
          id: string;
          is_for_birth_date: boolean;
          proof_deleted_at: string | null;
          proof_route: string | null;
          proof_sent_at: string | null;
          status: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          decided_at?: string | null;
          decision_reason?: string | null;
          guardian_confirmed?: boolean;
          id?: string;
          is_for_birth_date?: boolean;
          proof_deleted_at?: string | null;
          proof_route?: string | null;
          proof_sent_at?: string | null;
          status?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          decided_at?: string | null;
          decision_reason?: string | null;
          guardian_confirmed?: boolean;
          id?: string;
          is_for_birth_date?: boolean;
          proof_deleted_at?: string | null;
          proof_route?: string | null;
          proof_sent_at?: string | null;
          status?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'manual_age_checks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      markets: {
        Row: {
          country_code: string;
          created_at: string;
          id: string;
          is_open: boolean;
          languages: string[];
          legal_check: Database['public']['Enums']['legal_check_status'];
          minimum_age: number;
          status: Database['public']['Enums']['market_status'];
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          country_code: string;
          created_at?: string;
          id?: string;
          is_open?: boolean;
          languages: string[];
          legal_check?: Database['public']['Enums']['legal_check_status'];
          minimum_age?: number;
          status?: Database['public']['Enums']['market_status'];
          updated_at?: string;
        };
        Update: {
          country_code?: string;
          created_at?: string;
          id?: string;
          is_open?: boolean;
          languages?: string[];
          legal_check?: Database['public']['Enums']['legal_check_status'];
          minimum_age?: number;
          status?: Database['public']['Enums']['market_status'];
          updated_at?: string;
        };
        Relationships: [];
      };
      member_hints: {
        Row: {
          closed_at: string | null;
          created_at: string;
          hint_key: string;
          id: string;
          last_shown_on: string | null;
          times_shown: number;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          closed_at?: string | null;
          created_at?: string;
          hint_key: string;
          id?: string;
          last_shown_on?: string | null;
          times_shown?: number;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          closed_at?: string | null;
          created_at?: string;
          hint_key?: string;
          id?: string;
          last_shown_on?: string | null;
          times_shown?: number;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'member_hints_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      member_last_active: {
        Row: {
          active_on: string;
          created_at: string;
          minute_noted_at: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          active_on: string;
          created_at?: string;
          minute_noted_at?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          active_on?: string;
          created_at?: string;
          minute_noted_at?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'member_last_active_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      messages: {
        Row: {
          body: string;
          conversation_id: string;
          created_at: string;
          deleted_at: string | null;
          id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          body: string;
          conversation_id: string;
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          body?: string;
          conversation_id?: string;
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'messages_conversation_id_fkey';
            columns: ['conversation_id'];
            isOneToOne: false;
            referencedRelation: 'conversations';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'messages_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      moderated_items: {
        Row: {
          case_id: string | null;
          created_at: string;
          id: string;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          moderated_by_user_id: string;
          note: string;
          restore_reason: string | null;
          restored_at: string | null;
          restored_by_user_id: string | null;
          sanction_id: string | null;
          space_id: string | null;
          state: Database['public']['Enums']['moderated_state'];
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          case_id?: string | null;
          created_at?: string;
          id?: string;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          moderated_by_user_id: string;
          note: string;
          restore_reason?: string | null;
          restored_at?: string | null;
          restored_by_user_id?: string | null;
          sanction_id?: string | null;
          space_id?: string | null;
          state: Database['public']['Enums']['moderated_state'];
          updated_at?: string;
          user_id: string;
        };
        Update: {
          case_id?: string | null;
          created_at?: string;
          id?: string;
          item_id?: string;
          item_type?: Database['public']['Enums']['reportable_type'];
          moderated_by_user_id?: string;
          note?: string;
          restore_reason?: string | null;
          restored_at?: string | null;
          restored_by_user_id?: string | null;
          sanction_id?: string | null;
          space_id?: string | null;
          state?: Database['public']['Enums']['moderated_state'];
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'moderated_items_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'moderated_items_moderated_by_user_id_fkey';
            columns: ['moderated_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'moderated_items_restored_by_user_id_fkey';
            columns: ['restored_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'moderated_items_sanction_id_fkey';
            columns: ['sanction_id'];
            isOneToOne: false;
            referencedRelation: 'sanctions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'moderated_items_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'moderated_items_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      moderator_mail_messages: {
        Row: {
          body: string;
          created_at: string;
          from_team: boolean;
          id: string;
          is_internal_note: boolean;
          thread_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          body: string;
          created_at?: string;
          from_team?: boolean;
          id?: string;
          is_internal_note?: boolean;
          thread_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          body?: string;
          created_at?: string;
          from_team?: boolean;
          id?: string;
          is_internal_note?: boolean;
          thread_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'moderator_mail_messages_thread_id_fkey';
            columns: ['thread_id'];
            isOneToOne: false;
            referencedRelation: 'moderator_mail_threads';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'moderator_mail_messages_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      moderator_mail_threads: {
        Row: {
          assigned_to_user_id: string | null;
          created_at: string;
          id: string;
          last_message_at: string;
          reference: string;
          statement_id: string | null;
          status: string;
          subject: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          assigned_to_user_id?: string | null;
          created_at?: string;
          id?: string;
          last_message_at?: string;
          reference: string;
          statement_id?: string | null;
          status?: string;
          subject: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          assigned_to_user_id?: string | null;
          created_at?: string;
          id?: string;
          last_message_at?: string;
          reference?: string;
          statement_id?: string | null;
          status?: string;
          subject?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'moderator_mail_threads_assigned_to_user_id_fkey';
            columns: ['assigned_to_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'moderator_mail_threads_statement_id_fkey';
            columns: ['statement_id'];
            isOneToOne: false;
            referencedRelation: 'statements_of_reasons';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'moderator_mail_threads_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      moods: {
        Row: {
          created_at: string;
          id: string;
          name_en: string;
          name_ro: string;
          names: NonNullable<Json>;
          position: number;
          slug: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          name_en: string;
          name_ro: string;
          names?: NonNullable<Json>;
          position: number;
          slug: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          name_en?: string;
          name_ro?: string;
          names?: NonNullable<Json>;
          position?: number;
          slug?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      name_languages: {
        Row: {
          alphabet: string[];
          code: string | null;
          created_at: string;
          first_names: number;
          has_letter_pages: boolean;
          label: string;
          last_names: number;
          own_letters: NonNullable<Json>;
          site_language: string | null;
          slug: string;
          updated_at: string;
          words: NonNullable<Json>;
        };
        ComputedFields: never;
        Insert: {
          alphabet?: string[];
          code?: string | null;
          created_at?: string;
          first_names?: number;
          has_letter_pages?: never;
          label: string;
          last_names?: number;
          own_letters?: NonNullable<Json>;
          site_language?: string | null;
          slug: string;
          updated_at?: string;
          words?: NonNullable<Json>;
        };
        Update: {
          alphabet?: string[];
          code?: string | null;
          created_at?: string;
          first_names?: number;
          has_letter_pages?: never;
          label?: string;
          last_names?: number;
          own_letters?: NonNullable<Json>;
          site_language?: string | null;
          slug?: string;
          updated_at?: string;
          words?: NonNullable<Json>;
        };
        Relationships: [];
      };
      name_meaning_words: {
        Row: {
          created_at: string;
          id: number;
          search_words: NonNullable<Json>;
          texts: NonNullable<Json>;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: never;
          search_words?: NonNullable<Json>;
          texts: NonNullable<Json>;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          id?: never;
          search_words?: NonNullable<Json>;
          texts?: NonNullable<Json>;
          updated_at?: string;
        };
        Relationships: [];
      };
      notification_email_settings: {
        Row: {
          created_at: string;
          delivery: Database['public']['Enums']['email_delivery'];
          id: string;
          kind: Database['public']['Enums']['notification_kind'];
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          delivery: Database['public']['Enums']['email_delivery'];
          id?: string;
          kind: Database['public']['Enums']['notification_kind'];
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          delivery?: Database['public']['Enums']['email_delivery'];
          id?: string;
          kind?: Database['public']['Enums']['notification_kind'];
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'notification_email_settings_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      notifications: {
        Row: {
          actor_count: number;
          actor_user_ids: string[];
          appeal_id: string | null;
          case_id: string | null;
          change_request_id: string | null;
          chapter_id: string | null;
          comment_id: string | null;
          created_at: string;
          data_request_id: string | null;
          decision: Database['public']['Enums']['moderation_action'] | null;
          first_reader_item_id: string | null;
          forum_thread_id: string | null;
          group_key: string | null;
          id: string;
          is_required: boolean;
          kind: Database['public']['Enums']['notification_kind'];
          landing_page_id: string | null;
          live_session_id: string | null;
          mail_thread_id: string | null;
          profile_change_id: string | null;
          read_at: string | null;
          space_id: string | null;
          statement_id: string | null;
          story_id: string | null;
          story_revision_id: string | null;
          updated_at: string;
          user_id: string;
          writer_rank: Database['public']['Enums']['writer_rank'] | null;
          first_reader_note_is_shown: boolean | null;
          first_reader_note_json: Json | null;
          notification_is_shown: boolean | null;
          notification_json: Json | null;
          phone_notification_may_send: boolean | null;
        };
        ComputedFields:
          | 'first_reader_note_is_shown'
          | 'first_reader_note_json'
          | 'notification_is_shown'
          | 'notification_json'
          | 'phone_notification_may_send';
        Insert: {
          actor_count?: number;
          actor_user_ids?: string[];
          appeal_id?: string | null;
          case_id?: string | null;
          change_request_id?: string | null;
          chapter_id?: string | null;
          comment_id?: string | null;
          created_at?: string;
          data_request_id?: string | null;
          decision?: Database['public']['Enums']['moderation_action'] | null;
          first_reader_item_id?: string | null;
          forum_thread_id?: string | null;
          group_key?: string | null;
          id?: string;
          is_required?: boolean;
          kind: Database['public']['Enums']['notification_kind'];
          landing_page_id?: string | null;
          live_session_id?: string | null;
          mail_thread_id?: string | null;
          profile_change_id?: string | null;
          read_at?: string | null;
          space_id?: string | null;
          statement_id?: string | null;
          story_id?: string | null;
          story_revision_id?: string | null;
          updated_at?: string;
          user_id: string;
          writer_rank?: Database['public']['Enums']['writer_rank'] | null;
        };
        Update: {
          actor_count?: number;
          actor_user_ids?: string[];
          appeal_id?: string | null;
          case_id?: string | null;
          change_request_id?: string | null;
          chapter_id?: string | null;
          comment_id?: string | null;
          created_at?: string;
          data_request_id?: string | null;
          decision?: Database['public']['Enums']['moderation_action'] | null;
          first_reader_item_id?: string | null;
          forum_thread_id?: string | null;
          group_key?: string | null;
          id?: string;
          is_required?: boolean;
          kind?: Database['public']['Enums']['notification_kind'];
          landing_page_id?: string | null;
          live_session_id?: string | null;
          mail_thread_id?: string | null;
          profile_change_id?: string | null;
          read_at?: string | null;
          space_id?: string | null;
          statement_id?: string | null;
          story_id?: string | null;
          story_revision_id?: string | null;
          updated_at?: string;
          user_id?: string;
          writer_rank?: Database['public']['Enums']['writer_rank'] | null;
        };
        Relationships: [
          {
            foreignKeyName: 'notifications_appeal_id_fkey';
            columns: ['appeal_id'];
            isOneToOne: false;
            referencedRelation: 'appeals';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_change_request_id_fkey';
            columns: ['change_request_id'];
            isOneToOne: false;
            referencedRelation: 'customisation_change_requests';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_comment_id_fkey';
            columns: ['comment_id'];
            isOneToOne: false;
            referencedRelation: 'comments';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_data_request_id_fkey';
            columns: ['data_request_id'];
            isOneToOne: false;
            referencedRelation: 'data_requests';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_forum_thread_id_fkey';
            columns: ['forum_thread_id'];
            isOneToOne: false;
            referencedRelation: 'forum_threads';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_landing_page_id_fkey';
            columns: ['landing_page_id'];
            isOneToOne: false;
            referencedRelation: 'landing_pages';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_live_session_id_fkey';
            columns: ['live_session_id'];
            isOneToOne: false;
            referencedRelation: 'live_sessions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_mail_thread_id_fkey';
            columns: ['mail_thread_id'];
            isOneToOne: false;
            referencedRelation: 'moderator_mail_threads';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_profile_change_id_fkey';
            columns: ['profile_change_id'];
            isOneToOne: false;
            referencedRelation: 'profile_staff_changes';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_statement_id_fkey';
            columns: ['statement_id'];
            isOneToOne: false;
            referencedRelation: 'statements_of_reasons';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_story_revision_id_fkey';
            columns: ['story_revision_id'];
            isOneToOne: false;
            referencedRelation: 'story_revisions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'notifications_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      on_call_alerts: {
        Row: {
          acknowledged_at: string | null;
          acknowledged_by_user_id: string | null;
          alerted_at: string | null;
          case_id: string | null;
          created_at: string;
          escalated_at: string | null;
          id: string;
          kind: string;
          notice_id: string | null;
          on_call_user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          acknowledged_at?: string | null;
          acknowledged_by_user_id?: string | null;
          alerted_at?: string | null;
          case_id?: string | null;
          created_at?: string;
          escalated_at?: string | null;
          id?: string;
          kind: string;
          notice_id?: string | null;
          on_call_user_id?: string | null;
        };
        Update: {
          acknowledged_at?: string | null;
          acknowledged_by_user_id?: string | null;
          alerted_at?: string | null;
          case_id?: string | null;
          created_at?: string;
          escalated_at?: string | null;
          id?: string;
          kind?: string;
          notice_id?: string | null;
          on_call_user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'on_call_alerts_acknowledged_by_user_id_fkey';
            columns: ['acknowledged_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'on_call_alerts_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'on_call_alerts_notice_id_fkey';
            columns: ['notice_id'];
            isOneToOne: false;
            referencedRelation: 'public_notices';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'on_call_alerts_on_call_user_id_fkey';
            columns: ['on_call_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      on_call_rota: {
        Row: {
          created_at: string;
          created_by_user_id: string;
          ends_at: string;
          id: string;
          starts_at: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          created_by_user_id: string;
          ends_at: string;
          id?: string;
          starts_at: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          created_by_user_id?: string;
          ends_at?: string;
          id?: string;
          starts_at?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'on_call_rota_created_by_user_id_fkey';
            columns: ['created_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'on_call_rota_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      page_search_overrides: {
        Row: {
          created_at: string;
          description: string | null;
          id: string;
          language: string;
          page_path: string;
          title: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          description?: string | null;
          id?: string;
          language: string;
          page_path: string;
          title?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          description?: string | null;
          id?: string;
          language?: string;
          page_path?: string;
          title?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'page_search_overrides_language_fkey';
            columns: ['language'];
            isOneToOne: false;
            referencedRelation: 'languages';
            referencedColumns: ['code'];
          },
          {
            foreignKeyName: 'page_search_overrides_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      paragraph_shares: {
        Row: {
          chapter_id: string;
          paragraph_key: string;
          shared_on: string;
          total: number;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          paragraph_key: string;
          shared_on: string;
          total?: number;
        };
        Update: {
          chapter_id?: string;
          paragraph_key?: string;
          shared_on?: string;
          total?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'paragraph_shares_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
        ];
      };
      parental_consents: {
        Row: {
          created_at: string;
          decided_at: string | null;
          id: string;
          is_guardian_confirmed: boolean;
          language: string;
          parent_email: string;
          privacy_version_id: string | null;
          spotlight_agreed_at: string | null;
          spotlight_requested_at: string | null;
          spotlight_token_hash: string | null;
          spotlight_withdrawn_at: string | null;
          status: string;
          terms_version_id: string | null;
          token_hash: string;
          updated_at: string;
          user_id: string;
          withdrawn_at: string | null;
          withdrawn_by: string | null;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          decided_at?: string | null;
          id?: string;
          is_guardian_confirmed?: boolean;
          language: string;
          parent_email: string;
          privacy_version_id?: string | null;
          spotlight_agreed_at?: string | null;
          spotlight_requested_at?: string | null;
          spotlight_token_hash?: string | null;
          spotlight_withdrawn_at?: string | null;
          status?: string;
          terms_version_id?: string | null;
          token_hash: string;
          updated_at?: string;
          user_id: string;
          withdrawn_at?: string | null;
          withdrawn_by?: string | null;
        };
        Update: {
          created_at?: string;
          decided_at?: string | null;
          id?: string;
          is_guardian_confirmed?: boolean;
          language?: string;
          parent_email?: string;
          privacy_version_id?: string | null;
          spotlight_agreed_at?: string | null;
          spotlight_requested_at?: string | null;
          spotlight_token_hash?: string | null;
          spotlight_withdrawn_at?: string | null;
          status?: string;
          terms_version_id?: string | null;
          token_hash?: string;
          updated_at?: string;
          user_id?: string;
          withdrawn_at?: string | null;
          withdrawn_by?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'parental_consents_privacy_version_id_fkey';
            columns: ['privacy_version_id'];
            isOneToOne: false;
            referencedRelation: 'legal_document_versions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'parental_consents_terms_version_id_fkey';
            columns: ['terms_version_id'];
            isOneToOne: false;
            referencedRelation: 'legal_document_versions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'parental_consents_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      phone_addresses: {
        Row: {
          address: string;
          created_at: string;
          id: string;
          last_opened_at: string;
          platform: string;
          session_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          address: string;
          created_at?: string;
          id?: string;
          last_opened_at?: string;
          platform: string;
          session_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          address?: string;
          created_at?: string;
          id?: string;
          last_opened_at?: string;
          platform?: string;
          session_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'phone_addresses_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      picture_checks: {
        Row: {
          attempts: number;
          bucket: string;
          case_id: string | null;
          chapter_id: string | null;
          checked_at: string | null;
          created_at: string;
          deleted_at: string | null;
          file_sha256: string | null;
          flags: NonNullable<Json>;
          id: string;
          kind: Database['public']['Enums']['picture_kind'];
          path: string;
          preserve_until: string | null;
          provider: string | null;
          rights_confirmed_at: string | null;
          status: Database['public']['Enums']['picture_status'];
          story_id: string | null;
          updated_at: string;
          uploader_ip_period: string | null;
          uploader_ip_scrambled: string | null;
          user_id: string;
          abuse_image_is_cleared: boolean | null;
          chapter_picture_may_show: boolean | null;
          open_picture_review_case: string | null;
          picture_needs_person: boolean | null;
          picture_page_may_show: boolean | null;
          picture_state_json: Json | null;
          show_passed_avatar: undefined | null;
        };
        ComputedFields:
          | 'abuse_image_is_cleared'
          | 'chapter_picture_may_show'
          | 'open_picture_review_case'
          | 'picture_needs_person'
          | 'picture_page_may_show'
          | 'picture_state_json'
          | 'show_passed_avatar';
        Insert: {
          attempts?: number;
          bucket: string;
          case_id?: string | null;
          chapter_id?: string | null;
          checked_at?: string | null;
          created_at?: string;
          deleted_at?: string | null;
          file_sha256?: string | null;
          flags?: NonNullable<Json>;
          id?: string;
          kind: Database['public']['Enums']['picture_kind'];
          path: string;
          preserve_until?: string | null;
          provider?: string | null;
          rights_confirmed_at?: string | null;
          status?: Database['public']['Enums']['picture_status'];
          story_id?: string | null;
          updated_at?: string;
          uploader_ip_period?: string | null;
          uploader_ip_scrambled?: string | null;
          user_id: string;
        };
        Update: {
          attempts?: number;
          bucket?: string;
          case_id?: string | null;
          chapter_id?: string | null;
          checked_at?: string | null;
          created_at?: string;
          deleted_at?: string | null;
          file_sha256?: string | null;
          flags?: NonNullable<Json>;
          id?: string;
          kind?: Database['public']['Enums']['picture_kind'];
          path?: string;
          preserve_until?: string | null;
          provider?: string | null;
          rights_confirmed_at?: string | null;
          status?: Database['public']['Enums']['picture_status'];
          story_id?: string | null;
          updated_at?: string;
          uploader_ip_period?: string | null;
          uploader_ip_scrambled?: string | null;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'picture_checks_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'picture_checks_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'picture_checks_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'picture_checks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      platform_total_answers: {
        Row: {
          answer: NonNullable<Json>;
          counted_at: string;
          counted_on: string;
          question: string;
        };
        ComputedFields: never;
        Insert: {
          answer: NonNullable<Json>;
          counted_at?: string;
          counted_on: string;
          question: string;
        };
        Update: {
          answer?: NonNullable<Json>;
          counted_at?: string;
          counted_on?: string;
          question?: string;
        };
        Relationships: [];
      };
      platform_total_calls: {
        Row: {
          called_at: string;
          id: string;
          question: string;
        };
        ComputedFields: never;
        Insert: {
          called_at?: string;
          id?: string;
          question: string;
        };
        Update: {
          called_at?: string;
          id?: string;
          question?: string;
        };
        Relationships: [];
      };
      profile_staff_changes: {
        Row: {
          after_value: string | null;
          before_value: string | null;
          changed_by_user_id: string;
          created_at: string;
          detail: string;
          id: string;
          reason_text: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          after_value?: string | null;
          before_value?: string | null;
          changed_by_user_id: string;
          created_at?: string;
          detail: string;
          id?: string;
          reason_text: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          after_value?: string | null;
          before_value?: string | null;
          changed_by_user_id?: string;
          created_at?: string;
          detail?: string;
          id?: string;
          reason_text?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'profile_staff_changes_changed_by_user_id_fkey';
            columns: ['changed_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'profile_staff_changes_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      profiles: {
        Row: {
          adults_may_message: boolean;
          age_check_method: Database['public']['Enums']['age_check_method'] | null;
          age_check_result: Database['public']['Enums']['age_check_result'];
          age_checked_at: string | null;
          age_country_email_due_at: string | null;
          age_email_claimed_at: string | null;
          age_warning_sent_at: string | null;
          age_warning_sent_for: string | null;
          appearance_saved_at: string | null;
          avatar_picture_id: string | null;
          avatar_recipe: Json | null;
          bio: string;
          birth_date: string | null;
          birth_month: number | null;
          birth_year: number | null;
          birthday_month: number | null;
          checks_personal_details: boolean | null;
          colour_mode: string;
          confirm_reminder_attempts: number;
          confirm_reminder_claimed_at: string | null;
          confirm_reminder_sent_at: string | null;
          consent_grace_until: string | null;
          country_chosen_at: string | null;
          country_code: string | null;
          created_at: string;
          deleted_at: string | null;
          founding_member_since: string | null;
          handle: string | null;
          handle_changed_at: string | null;
          handle_skeleton: string | null;
          handle_slug: string | null;
          headline: string;
          high_contrast: boolean;
          highest_rank_notified: Database['public']['Enums']['writer_rank'] | null;
          id: string;
          initials_colour: string;
          is_staff_account: boolean;
          last_active_at: string | null;
          legal_region_code: string;
          less_motion: boolean;
          library_visible_to: Database['public']['Enums']['library_audience'];
          locale: string;
          look: string;
          marketing_email_opt_in: boolean;
          mature_content_ok_at: string | null;
          message_emails_on: boolean | null;
          message_quiet_from: string | null;
          message_quiet_hours_on: boolean | null;
          message_quiet_until: string | null;
          messages_from: Database['public']['Enums']['message_audience'] | null;
          onboarded_at: string | null;
          pen_name: string | null;
          pen_name_changed_at: string | null;
          pro_reason: string | null;
          pro_until: string | null;
          profile_visible_to: Database['public']['Enums']['profile_audience'] | null;
          reading_languages: string[] | null;
          region_code: string | null;
          rules_walkthrough_seen_at: string | null;
          shows_in_writing_now: boolean | null;
          shows_online_status: boolean;
          shows_reader_level: boolean;
          shows_stories_in_search: boolean | null;
          signature: string | null;
          signature_picture_id: string | null;
          suggest_me: boolean | null;
          suggests_from_reading: boolean | null;
          teacher_badge_since: string | null;
          time_zone: string | null;
          updated_at: string;
          website_url: string | null;
          age_check_can_ask_manual: boolean | null;
          age_check_can_start_for: boolean | null;
          age_check_threshold_for: number | null;
          age_proof_can_send: boolean | null;
          bio_for_caller: string | null;
          checks_personal_details_of: boolean | null;
          country_asks_for_age_check: boolean | null;
          face_check_minimum_age: number | null;
          latest_age_proof: Json | null;
          message_age_group: string | null;
          message_audience_of: Database['public']['Enums']['message_audience'] | null;
          message_email_choices: Json | null;
          profile_audience_of: Database['public']['Enums']['profile_audience'] | null;
          profile_is_shown_to_caller: boolean | null;
          teacher_check_can_ask: boolean | null;
        };
        ComputedFields:
          | 'age_check_can_ask_manual'
          | 'age_check_can_start_for'
          | 'age_check_threshold_for'
          | 'age_proof_can_send'
          | 'bio_for_caller'
          | 'checks_personal_details_of'
          | 'country_asks_for_age_check'
          | 'face_check_minimum_age'
          | 'latest_age_proof'
          | 'message_age_group'
          | 'message_audience_of'
          | 'message_email_choices'
          | 'profile_audience_of'
          | 'profile_is_shown_to_caller'
          | 'teacher_check_can_ask';
        Insert: {
          adults_may_message?: boolean;
          age_check_method?: Database['public']['Enums']['age_check_method'] | null;
          age_check_result?: Database['public']['Enums']['age_check_result'];
          age_checked_at?: string | null;
          age_country_email_due_at?: string | null;
          age_email_claimed_at?: string | null;
          age_warning_sent_at?: string | null;
          age_warning_sent_for?: string | null;
          appearance_saved_at?: string | null;
          avatar_picture_id?: string | null;
          avatar_recipe?: Json | null;
          bio?: string;
          birth_date?: string | null;
          birth_month?: number | null;
          birth_year?: number | null;
          birthday_month?: number | null;
          checks_personal_details?: boolean | null;
          colour_mode?: string;
          confirm_reminder_attempts?: number;
          confirm_reminder_claimed_at?: string | null;
          confirm_reminder_sent_at?: string | null;
          consent_grace_until?: string | null;
          country_chosen_at?: string | null;
          country_code?: string | null;
          created_at?: string;
          deleted_at?: string | null;
          founding_member_since?: string | null;
          handle?: string | null;
          handle_changed_at?: string | null;
          handle_skeleton?: string | null;
          handle_slug?: string | null;
          headline?: string;
          high_contrast?: boolean;
          highest_rank_notified?: Database['public']['Enums']['writer_rank'] | null;
          id: string;
          initials_colour?: string;
          is_staff_account?: boolean;
          last_active_at?: string | null;
          legal_region_code?: string;
          less_motion?: boolean;
          library_visible_to?: Database['public']['Enums']['library_audience'];
          locale?: string;
          look?: string;
          marketing_email_opt_in?: boolean;
          mature_content_ok_at?: string | null;
          message_emails_on?: boolean | null;
          message_quiet_from?: string | null;
          message_quiet_hours_on?: boolean | null;
          message_quiet_until?: string | null;
          messages_from?: Database['public']['Enums']['message_audience'] | null;
          onboarded_at?: string | null;
          pen_name?: string | null;
          pen_name_changed_at?: string | null;
          pro_reason?: string | null;
          pro_until?: string | null;
          profile_visible_to?: Database['public']['Enums']['profile_audience'] | null;
          reading_languages?: string[] | null;
          region_code?: string | null;
          rules_walkthrough_seen_at?: string | null;
          shows_in_writing_now?: boolean | null;
          shows_online_status?: boolean;
          shows_reader_level?: boolean;
          shows_stories_in_search?: boolean | null;
          signature?: string | null;
          signature_picture_id?: string | null;
          suggest_me?: boolean | null;
          suggests_from_reading?: boolean | null;
          teacher_badge_since?: string | null;
          time_zone?: string | null;
          updated_at?: string;
          website_url?: string | null;
        };
        Update: {
          adults_may_message?: boolean;
          age_check_method?: Database['public']['Enums']['age_check_method'] | null;
          age_check_result?: Database['public']['Enums']['age_check_result'];
          age_checked_at?: string | null;
          age_country_email_due_at?: string | null;
          age_email_claimed_at?: string | null;
          age_warning_sent_at?: string | null;
          age_warning_sent_for?: string | null;
          appearance_saved_at?: string | null;
          avatar_picture_id?: string | null;
          avatar_recipe?: Json | null;
          bio?: string;
          birth_date?: string | null;
          birth_month?: number | null;
          birth_year?: number | null;
          birthday_month?: number | null;
          checks_personal_details?: boolean | null;
          colour_mode?: string;
          confirm_reminder_attempts?: number;
          confirm_reminder_claimed_at?: string | null;
          confirm_reminder_sent_at?: string | null;
          consent_grace_until?: string | null;
          country_chosen_at?: string | null;
          country_code?: string | null;
          created_at?: string;
          deleted_at?: string | null;
          founding_member_since?: string | null;
          handle?: string | null;
          handle_changed_at?: string | null;
          handle_skeleton?: string | null;
          handle_slug?: string | null;
          headline?: string;
          high_contrast?: boolean;
          highest_rank_notified?: Database['public']['Enums']['writer_rank'] | null;
          id?: string;
          initials_colour?: string;
          is_staff_account?: boolean;
          last_active_at?: string | null;
          legal_region_code?: string;
          less_motion?: boolean;
          library_visible_to?: Database['public']['Enums']['library_audience'];
          locale?: string;
          look?: string;
          marketing_email_opt_in?: boolean;
          mature_content_ok_at?: string | null;
          message_emails_on?: boolean | null;
          message_quiet_from?: string | null;
          message_quiet_hours_on?: boolean | null;
          message_quiet_until?: string | null;
          messages_from?: Database['public']['Enums']['message_audience'] | null;
          onboarded_at?: string | null;
          pen_name?: string | null;
          pen_name_changed_at?: string | null;
          pro_reason?: string | null;
          pro_until?: string | null;
          profile_visible_to?: Database['public']['Enums']['profile_audience'] | null;
          reading_languages?: string[] | null;
          region_code?: string | null;
          rules_walkthrough_seen_at?: string | null;
          shows_in_writing_now?: boolean | null;
          shows_online_status?: boolean;
          shows_reader_level?: boolean;
          shows_stories_in_search?: boolean | null;
          signature?: string | null;
          signature_picture_id?: string | null;
          suggest_me?: boolean | null;
          suggests_from_reading?: boolean | null;
          teacher_badge_since?: string | null;
          time_zone?: string | null;
          updated_at?: string;
          website_url?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'profiles_avatar_picture_id_fkey';
            columns: ['avatar_picture_id'];
            isOneToOne: false;
            referencedRelation: 'picture_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'profiles_region_code_fkey';
            columns: ['region_code'];
            isOneToOne: false;
            referencedRelation: 'regions';
            referencedColumns: ['code'];
          },
          {
            foreignKeyName: 'profiles_signature_picture_id_fkey';
            columns: ['signature_picture_id'];
            isOneToOne: false;
            referencedRelation: 'picture_checks';
            referencedColumns: ['id'];
          },
        ];
      };
      prompt_picks: {
        Row: {
          created_at: string;
          id: string;
          position: number;
          removed_at: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
          writing_prompt_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          position: number;
          removed_at?: string | null;
          story_id: string;
          updated_at?: string;
          user_id: string;
          writing_prompt_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          position?: number;
          removed_at?: string | null;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
          writing_prompt_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'prompt_picks_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'prompt_picks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'prompt_picks_writing_prompt_id_fkey';
            columns: ['writing_prompt_id'];
            isOneToOne: false;
            referencedRelation: 'writing_prompts';
            referencedColumns: ['id'];
          },
        ];
      };
      public_form_sends: {
        Row: {
          address_key: string;
          created_at: string;
          form_name: string;
          id: string;
          sender_key: string | null;
        };
        ComputedFields: never;
        Insert: {
          address_key: string;
          created_at?: string;
          form_name: string;
          id?: string;
          sender_key?: string | null;
        };
        Update: {
          address_key?: string;
          created_at?: string;
          form_name?: string;
          id?: string;
          sender_key?: string | null;
        };
        Relationships: [];
      };
      public_notices: {
        Row: {
          authority_name: string | null;
          case_id: string | null;
          closed_at: string | null;
          content_url: string;
          copy_source_author: string | null;
          copy_source_passage: string | null;
          copy_source_reference: string | null;
          copy_source_title: string | null;
          created_at: string;
          decided_at: string | null;
          decision_emailed_at: string | null;
          explanation: string;
          good_faith_confirmed: boolean;
          id: string;
          item_id: string | null;
          item_type: Database['public']['Enums']['reportable_type'] | null;
          kind: string;
          language: string;
          notifier_email: string | null;
          notifier_name: string | null;
          order_reference: string | null;
          owner_user_id: string | null;
          reason: Database['public']['Enums']['report_reason'] | null;
          received_at: string;
          reference: string;
          support_ticket_id: string | null;
          support_ticket_number: number | null;
          updated_at: string;
          attach_notice_to_case: string | null;
        };
        ComputedFields: 'attach_notice_to_case';
        Insert: {
          authority_name?: string | null;
          case_id?: string | null;
          closed_at?: string | null;
          content_url: string;
          copy_source_author?: string | null;
          copy_source_passage?: string | null;
          copy_source_reference?: string | null;
          copy_source_title?: string | null;
          created_at?: string;
          decided_at?: string | null;
          decision_emailed_at?: string | null;
          explanation: string;
          good_faith_confirmed?: boolean;
          id?: string;
          item_id?: string | null;
          item_type?: Database['public']['Enums']['reportable_type'] | null;
          kind: string;
          language?: string;
          notifier_email?: string | null;
          notifier_name?: string | null;
          order_reference?: string | null;
          owner_user_id?: string | null;
          reason?: Database['public']['Enums']['report_reason'] | null;
          received_at?: string;
          reference: string;
          support_ticket_id?: string | null;
          support_ticket_number?: number | null;
          updated_at?: string;
        };
        Update: {
          authority_name?: string | null;
          case_id?: string | null;
          closed_at?: string | null;
          content_url?: string;
          copy_source_author?: string | null;
          copy_source_passage?: string | null;
          copy_source_reference?: string | null;
          copy_source_title?: string | null;
          created_at?: string;
          decided_at?: string | null;
          decision_emailed_at?: string | null;
          explanation?: string;
          good_faith_confirmed?: boolean;
          id?: string;
          item_id?: string | null;
          item_type?: Database['public']['Enums']['reportable_type'] | null;
          kind?: string;
          language?: string;
          notifier_email?: string | null;
          notifier_name?: string | null;
          order_reference?: string | null;
          owner_user_id?: string | null;
          reason?: Database['public']['Enums']['report_reason'] | null;
          received_at?: string;
          reference?: string;
          support_ticket_id?: string | null;
          support_ticket_number?: number | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'public_notices_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'public_notices_owner_user_id_fkey';
            columns: ['owner_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'public_notices_support_ticket_id_fkey';
            columns: ['support_ticket_id'];
            isOneToOne: false;
            referencedRelation: 'support_tickets';
            referencedColumns: ['id'];
          },
        ];
      };
      push_daily_counts: {
        Row: {
          created_at: string;
          day: string;
          failed_count: number;
          id: string;
          sent_count: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          day: string;
          failed_count?: number;
          id?: string;
          sent_count?: number;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          day?: string;
          failed_count?: number;
          id?: string;
          sent_count?: number;
          updated_at?: string;
        };
        Relationships: [];
      };
      push_outbox: {
        Row: {
          attempts: number;
          claimed_at: string | null;
          created_at: string;
          id: string;
          notification_id: string;
          send_after: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          attempts?: number;
          claimed_at?: string | null;
          created_at?: string;
          id?: string;
          notification_id: string;
          send_after?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          attempts?: number;
          claimed_at?: string | null;
          created_at?: string;
          id?: string;
          notification_id?: string;
          send_after?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'push_outbox_notification_id_fkey';
            columns: ['notification_id'];
            isOneToOne: true;
            referencedRelation: 'notifications';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'push_outbox_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      quote_cards: {
        Row: {
          chapter_id: string;
          created_at: string;
          id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          chapter_id?: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'quote_cards_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'quote_cards_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      rate_limit_events: {
        Row: {
          action: string;
          created_at: string;
          id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          action: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          action?: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'rate_limit_events_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      reading_goals: {
        Row: {
          category_slug: string | null;
          created_at: string;
          id: string;
          stories_per_month: number;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          category_slug?: string | null;
          created_at?: string;
          id?: string;
          stories_per_month: number;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          category_slug?: string | null;
          created_at?: string;
          id?: string;
          stories_per_month?: number;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'reading_goals_category_slug_fkey';
            columns: ['category_slug'];
            isOneToOne: false;
            referencedRelation: 'categories';
            referencedColumns: ['slug'];
          },
          {
            foreignKeyName: 'reading_goals_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      reading_habits: {
        Row: {
          created_at: string;
          daily_target_minutes: number | null;
          id: string;
          last_reminded_on: string | null;
          reminder_time: string | null;
          reminders_on: boolean;
          time_zone: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          daily_target_minutes?: number | null;
          id?: string;
          last_reminded_on?: string | null;
          reminder_time?: string | null;
          reminders_on?: boolean;
          time_zone: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          daily_target_minutes?: number | null;
          id?: string;
          last_reminded_on?: string | null;
          reminder_time?: string | null;
          reminders_on?: boolean;
          time_zone?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'reading_habits_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      reading_list_stories: {
        Row: {
          created_at: string;
          id: string;
          list_id: string;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          list_id: string;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          list_id?: string;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'reading_list_stories_list_id_fkey';
            columns: ['list_id'];
            isOneToOne: false;
            referencedRelation: 'reading_lists';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'reading_list_stories_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'reading_list_stories_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      reading_lists: {
        Row: {
          created_at: string;
          deleted_at: string | null;
          id: string;
          is_public: boolean;
          name: string;
          updated_at: string;
          user_id: string;
          reading_list_is_public: boolean | null;
          reading_list_is_visible: boolean | null;
          reading_list_json: Json | null;
        };
        ComputedFields: 'reading_list_is_public' | 'reading_list_is_visible' | 'reading_list_json';
        Insert: {
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          is_public?: boolean;
          name: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          is_public?: boolean;
          name?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'reading_lists_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      reading_minutes: {
        Row: {
          created_at: string;
          id: string;
          minutes: number;
          read_on: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          minutes: number;
          read_on: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          minutes?: number;
          read_on?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'reading_minutes_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      reading_positions: {
        Row: {
          chapter_id: string;
          created_at: string;
          device_kind: string;
          furthest_percent: number;
          id: string;
          percent: number;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          chapter_id: string;
          created_at?: string;
          device_kind: string;
          furthest_percent?: number;
          id?: string;
          percent: number;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          chapter_id?: string;
          created_at?: string;
          device_kind?: string;
          furthest_percent?: number;
          id?: string;
          percent?: number;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'reading_positions_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'reading_positions_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'reading_positions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      reading_preferences: {
        Row: {
          category_id: string | null;
          created_at: string;
          id: string;
          preference_kind: string;
          tag_id: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          category_id?: string | null;
          created_at?: string;
          id?: string;
          preference_kind: string;
          tag_id?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          category_id?: string | null;
          created_at?: string;
          id?: string;
          preference_kind?: string;
          tag_id?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'reading_preferences_category_id_fkey';
            columns: ['category_id'];
            isOneToOne: false;
            referencedRelation: 'categories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'reading_preferences_tag_id_fkey';
            columns: ['tag_id'];
            isOneToOne: false;
            referencedRelation: 'tags';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'reading_preferences_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      reading_settings: {
        Row: {
          created_at: string;
          font: Database['public']['Enums']['reading_font'];
          id: string;
          line_spacing: Database['public']['Enums']['reading_line_spacing'];
          line_width: Database['public']['Enums']['reading_line_width'];
          night_by_clock: boolean;
          night_from: string | null;
          night_until: string | null;
          paper: Database['public']['Enums']['reading_paper'];
          reading_ruler: boolean;
          side_panel: boolean;
          text_size: number | null;
          time_left: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          font?: Database['public']['Enums']['reading_font'];
          id?: string;
          line_spacing?: Database['public']['Enums']['reading_line_spacing'];
          line_width?: Database['public']['Enums']['reading_line_width'];
          night_by_clock?: boolean;
          night_from?: string | null;
          night_until?: string | null;
          paper?: Database['public']['Enums']['reading_paper'];
          reading_ruler?: boolean;
          side_panel?: boolean;
          text_size?: number | null;
          time_left?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          font?: Database['public']['Enums']['reading_font'];
          id?: string;
          line_spacing?: Database['public']['Enums']['reading_line_spacing'];
          line_width?: Database['public']['Enums']['reading_line_width'];
          night_by_clock?: boolean;
          night_from?: string | null;
          night_until?: string | null;
          paper?: Database['public']['Enums']['reading_paper'];
          reading_ruler?: boolean;
          side_panel?: boolean;
          text_size?: number | null;
          time_left?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'reading_settings_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      regions: {
        Row: {
          code: string;
          country_code: string;
          created_at: string;
          name_en: string;
          name_ro: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          code: string;
          country_code: string;
          created_at?: string;
          name_en: string;
          name_ro: string;
          updated_at?: string;
        };
        Update: {
          code?: string;
          country_code?: string;
          created_at?: string;
          name_en?: string;
          name_ro?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      remembered_places: {
        Row: {
          created_at: string;
          id: string;
          item_key: string;
          kind: Database['public']['Enums']['remembered_place_kind'];
          place: NonNullable<Json>;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          item_key: string;
          kind: Database['public']['Enums']['remembered_place_kind'];
          place: NonNullable<Json>;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          item_key?: string;
          kind?: Database['public']['Enums']['remembered_place_kind'];
          place?: NonNullable<Json>;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'remembered_places_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      removed_passages: {
        Row: {
          case_id: string | null;
          case_is_safeguarding: boolean;
          chapter_id: string;
          created_at: string;
          id: string;
          marker: string;
          marker_starts_at: number;
          put_back_at: string | null;
          removed_by_user_id: string;
          removed_text: string;
          story_id: string;
          story_revision_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          case_id?: string | null;
          case_is_safeguarding?: boolean;
          chapter_id: string;
          created_at?: string;
          id?: string;
          marker: string;
          marker_starts_at: number;
          put_back_at?: string | null;
          removed_by_user_id: string;
          removed_text: string;
          story_id: string;
          story_revision_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          case_id?: string | null;
          case_is_safeguarding?: boolean;
          chapter_id?: string;
          created_at?: string;
          id?: string;
          marker?: string;
          marker_starts_at?: number;
          put_back_at?: string | null;
          removed_by_user_id?: string;
          removed_text?: string;
          story_id?: string;
          story_revision_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'removed_passages_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'removed_passages_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'removed_passages_removed_by_user_id_fkey';
            columns: ['removed_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'removed_passages_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'removed_passages_story_revision_id_fkey';
            columns: ['story_revision_id'];
            isOneToOne: true;
            referencedRelation: 'story_revisions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'removed_passages_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      report_detail_requests: {
        Row: {
          answer: string | null;
          answered_at: string | null;
          case_id: string;
          created_at: string;
          id: string;
          question: string;
          report_id: string;
          requested_by_user_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          answer?: string | null;
          answered_at?: string | null;
          case_id: string;
          created_at?: string;
          id?: string;
          question: string;
          report_id: string;
          requested_by_user_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          answer?: string | null;
          answered_at?: string | null;
          case_id?: string;
          created_at?: string;
          id?: string;
          question?: string;
          report_id?: string;
          requested_by_user_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'report_detail_requests_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'report_detail_requests_report_id_fkey';
            columns: ['report_id'];
            isOneToOne: false;
            referencedRelation: 'reports';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'report_detail_requests_requested_by_user_id_fkey';
            columns: ['requested_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'report_detail_requests_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      report_reason_tiers: {
        Row: {
          created_at: string;
          id: string;
          is_safeguarding: boolean;
          reason: Database['public']['Enums']['report_reason'];
          tier: Database['public']['Enums']['case_tier'];
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          is_safeguarding?: boolean;
          reason: Database['public']['Enums']['report_reason'];
          tier: Database['public']['Enums']['case_tier'];
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          is_safeguarding?: boolean;
          reason?: Database['public']['Enums']['report_reason'];
          tier?: Database['public']['Enums']['case_tier'];
          updated_at?: string;
        };
        Relationships: [];
      };
      reports: {
        Row: {
          case_id: string | null;
          closed_at: string | null;
          copy_source_author: string | null;
          copy_source_passage: string | null;
          copy_source_reference: string | null;
          copy_source_title: string | null;
          created_at: string;
          details: string | null;
          id: string;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          reason: Database['public']['Enums']['report_reason'];
          reference: string;
          reported_passage: string | null;
          reported_user_id: string;
          reporter_age_band: Database['public']['Enums']['age_band'];
          source: string;
          updated_at: string;
          user_id: string;
          attach_report_to_case: string | null;
        };
        ComputedFields: 'attach_report_to_case';
        Insert: {
          case_id?: string | null;
          closed_at?: string | null;
          copy_source_author?: string | null;
          copy_source_passage?: string | null;
          copy_source_reference?: string | null;
          copy_source_title?: string | null;
          created_at?: string;
          details?: string | null;
          id?: string;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          reason: Database['public']['Enums']['report_reason'];
          reference: string;
          reported_passage?: string | null;
          reported_user_id: string;
          reporter_age_band: Database['public']['Enums']['age_band'];
          source?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          case_id?: string | null;
          closed_at?: string | null;
          copy_source_author?: string | null;
          copy_source_passage?: string | null;
          copy_source_reference?: string | null;
          copy_source_title?: string | null;
          created_at?: string;
          details?: string | null;
          id?: string;
          item_id?: string;
          item_type?: Database['public']['Enums']['reportable_type'];
          reason?: Database['public']['Enums']['report_reason'];
          reference?: string;
          reported_passage?: string | null;
          reported_user_id?: string;
          reporter_age_band?: Database['public']['Enums']['age_band'];
          source?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'reports_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'reports_reported_user_id_fkey';
            columns: ['reported_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'reports_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      reserved_names: {
        Row: {
          at_edge: boolean;
          created_at: string;
          folded_name: string;
          id: string;
          match_rule: string;
          name: string;
          reason: string;
          updated_at: string;
          with_digits: boolean;
        };
        ComputedFields: never;
        Insert: {
          at_edge?: boolean;
          created_at?: string;
          folded_name?: string;
          id?: string;
          match_rule?: string;
          name: string;
          reason: string;
          updated_at?: string;
          with_digits?: boolean;
        };
        Update: {
          at_edge?: boolean;
          created_at?: string;
          folded_name?: string;
          id?: string;
          match_rule?: string;
          name?: string;
          reason?: string;
          updated_at?: string;
          with_digits?: boolean;
        };
        Relationships: [];
      };
      retention_runs: {
        Row: {
          created_at: string;
          id: string;
          job_name: string;
          ran_at: string;
          rows_removed: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          job_name: string;
          ran_at?: string;
          rows_removed: number;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          job_name?: string;
          ran_at?: string;
          rows_removed?: number;
          updated_at?: string;
        };
        Relationships: [];
      };
      retired_certificate_codes: {
        Row: {
          code: string;
          created_at: string;
          id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          code: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
        };
        Update: {
          code?: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      safeguarding_referrals: {
        Row: {
          authority_name: string;
          authority_reference: string | null;
          case_id: string;
          created_at: string;
          id: string;
          is_police_report: boolean;
          note: string | null;
          referred_at: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          authority_name: string;
          authority_reference?: string | null;
          case_id: string;
          created_at?: string;
          id?: string;
          is_police_report?: boolean;
          note?: string | null;
          referred_at?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          authority_name?: string;
          authority_reference?: string | null;
          case_id?: string;
          created_at?: string;
          id?: string;
          is_police_report?: boolean;
          note?: string | null;
          referred_at?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'safeguarding_referrals_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'safeguarding_referrals_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      safety_contact_checks: {
        Row: {
          check_month: string;
          closed_at: string | null;
          closed_by_user_id: string | null;
          country_code: string;
          created_at: string;
          id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          check_month: string;
          closed_at?: string | null;
          closed_by_user_id?: string | null;
          country_code: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
        };
        Update: {
          check_month?: string;
          closed_at?: string | null;
          closed_by_user_id?: string | null;
          country_code?: string;
          created_at?: string;
          id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'safety_contact_checks_closed_by_user_id_fkey';
            columns: ['closed_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      safety_contact_gaps: {
        Row: {
          country_code: string;
          first_seen_at: string;
          id: string;
          last_seen_at: string;
          times_seen: number;
        };
        ComputedFields: never;
        Insert: {
          country_code: string;
          first_seen_at?: string;
          id?: string;
          last_seen_at?: string;
          times_seen?: number;
        };
        Update: {
          country_code?: string;
          first_seen_at?: string;
          id?: string;
          last_seen_at?: string;
          times_seen?: number;
        };
        Relationships: [];
      };
      safety_contacts: {
        Row: {
          checked_by: string;
          confidence: string;
          country_code: string;
          created_at: string;
          id: string;
          kind: Database['public']['Enums']['safety_contact_kind'];
          label: string;
          last_checked_by_user_id: string | null;
          last_checked_on: string;
          link: string | null;
          note: string | null;
          opening_hours: string | null;
          opening_hours_ro: string | null;
          phone_number: string | null;
          position: number;
          updated_at: string;
          safety_contact_values: Json | null;
        };
        ComputedFields: 'safety_contact_values';
        Insert: {
          checked_by?: string;
          confidence: string;
          country_code: string;
          created_at?: string;
          id?: string;
          kind: Database['public']['Enums']['safety_contact_kind'];
          label: string;
          last_checked_by_user_id?: string | null;
          last_checked_on: string;
          link?: string | null;
          note?: string | null;
          opening_hours?: string | null;
          opening_hours_ro?: string | null;
          phone_number?: string | null;
          position: number;
          updated_at?: string;
        };
        Update: {
          checked_by?: string;
          confidence?: string;
          country_code?: string;
          created_at?: string;
          id?: string;
          kind?: Database['public']['Enums']['safety_contact_kind'];
          label?: string;
          last_checked_by_user_id?: string | null;
          last_checked_on?: string;
          link?: string | null;
          note?: string | null;
          opening_hours?: string | null;
          opening_hours_ro?: string | null;
          phone_number?: string | null;
          position?: number;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'safety_contacts_last_checked_by_user_id_fkey';
            columns: ['last_checked_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      sanctions: {
        Row: {
          age_reason: string | null;
          applied_by_user_id: string;
          case_id: string | null;
          created_at: string;
          ends_at: string | null;
          id: string;
          kind: Database['public']['Enums']['sanction_kind'];
          lift_reason: string | null;
          lifted_at: string | null;
          lifted_by_user_id: string | null;
          note: string;
          starts_at: string;
          updated_at: string;
          user_id: string;
          was_under_18: boolean | null;
          ban_content_ends_at: string | null;
          ban_record_ends_at: string | null;
          hide_banned_account: number | null;
        };
        ComputedFields: 'ban_content_ends_at' | 'ban_record_ends_at' | 'hide_banned_account';
        Insert: {
          age_reason?: string | null;
          applied_by_user_id: string;
          case_id?: string | null;
          created_at?: string;
          ends_at?: string | null;
          id?: string;
          kind: Database['public']['Enums']['sanction_kind'];
          lift_reason?: string | null;
          lifted_at?: string | null;
          lifted_by_user_id?: string | null;
          note: string;
          starts_at?: string;
          updated_at?: string;
          user_id: string;
          was_under_18?: boolean | null;
        };
        Update: {
          age_reason?: string | null;
          applied_by_user_id?: string;
          case_id?: string | null;
          created_at?: string;
          ends_at?: string | null;
          id?: string;
          kind?: Database['public']['Enums']['sanction_kind'];
          lift_reason?: string | null;
          lifted_at?: string | null;
          lifted_by_user_id?: string | null;
          note?: string;
          starts_at?: string;
          updated_at?: string;
          user_id?: string;
          was_under_18?: boolean | null;
        };
        Relationships: [
          {
            foreignKeyName: 'sanctions_applied_by_user_id_fkey';
            columns: ['applied_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'sanctions_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'sanctions_lifted_by_user_id_fkey';
            columns: ['lifted_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'sanctions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      search_counts: {
        Row: {
          counted_on: string;
          result_size: string;
          searches: number;
          with_correction: number;
          with_filters: number;
        };
        ComputedFields: never;
        Insert: {
          counted_on: string;
          result_size: string;
          searches?: number;
          with_correction?: number;
          with_filters?: number;
        };
        Update: {
          counted_on?: string;
          result_size?: string;
          searches?: number;
          with_correction?: number;
          with_filters?: number;
        };
        Relationships: [];
      };
      search_words: {
        Row: {
          created_at: string;
          story_count: number;
          updated_at: string;
          word: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          story_count?: number;
          updated_at?: string;
          word: string;
        };
        Update: {
          created_at?: string;
          story_count?: number;
          updated_at?: string;
          word?: string;
        };
        Relationships: [];
      };
      settings: {
        Row: {
          created_at: string;
          description: string;
          id: string;
          is_public: boolean;
          key: string;
          updated_at: string;
          value: NonNullable<Json>;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          description: string;
          id?: string;
          is_public?: boolean;
          key: string;
          updated_at?: string;
          value: NonNullable<Json>;
        };
        Update: {
          created_at?: string;
          description?: string;
          id?: string;
          is_public?: boolean;
          key?: string;
          updated_at?: string;
          value?: NonNullable<Json>;
        };
        Relationships: [];
      };
      sign_in_failures: {
        Row: {
          created_at: string;
          email_hash: string;
          failed_at: string;
          id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          email_hash: string;
          failed_at?: string;
          id?: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          email_hash?: string;
          failed_at?: string;
          id?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      sign_up_ips: {
        Row: {
          created_at: string;
          id: string;
          ip_period: string;
          ip_scrambled: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          ip_period: string;
          ip_scrambled: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          ip_period?: string;
          ip_scrambled?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'sign_up_ips_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      sitemap_rows: {
        Row: {
          changed_on: string | null;
          created_at: string;
          path: string;
          position: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          changed_on?: string | null;
          created_at?: string;
          path: string;
          position: number;
          updated_at?: string;
        };
        Update: {
          changed_on?: string | null;
          created_at?: string;
          path?: string;
          position?: number;
          updated_at?: string;
        };
        Relationships: [];
      };
      space_blocks: {
        Row: {
          blocked_user_id: string;
          created_at: string;
          id: string;
          space_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          blocked_user_id: string;
          created_at?: string;
          id?: string;
          space_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          blocked_user_id?: string;
          created_at?: string;
          id?: string;
          space_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'space_blocks_blocked_user_id_fkey';
            columns: ['blocked_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'space_blocks_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'space_blocks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      space_join_notes: {
        Row: {
          created_at: string;
          deleted_at: string | null;
          id: string;
          note: string;
          space_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          note: string;
          space_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          note?: string;
          space_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'space_join_notes_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'space_join_notes_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      space_members: {
        Row: {
          created_at: string;
          id: string;
          joined_at: string | null;
          moderator_invite_powers: Database['public']['Enums']['space_power'][] | null;
          moderator_invited_at: string | null;
          powers: Database['public']['Enums']['space_power'][];
          requested_at: string;
          role: Database['public']['Enums']['space_member_role'];
          space_id: string;
          status: Database['public']['Enums']['space_member_status'];
          updated_at: string;
          user_id: string;
          welcome_seen_at: string | null;
          space_join_note_for: Json | null;
        };
        ComputedFields: 'space_join_note_for';
        Insert: {
          created_at?: string;
          id?: string;
          joined_at?: string | null;
          moderator_invite_powers?: Database['public']['Enums']['space_power'][] | null;
          moderator_invited_at?: string | null;
          powers?: Database['public']['Enums']['space_power'][];
          requested_at?: string;
          role?: Database['public']['Enums']['space_member_role'];
          space_id: string;
          status?: Database['public']['Enums']['space_member_status'];
          updated_at?: string;
          user_id: string;
          welcome_seen_at?: string | null;
        };
        Update: {
          created_at?: string;
          id?: string;
          joined_at?: string | null;
          moderator_invite_powers?: Database['public']['Enums']['space_power'][] | null;
          moderator_invited_at?: string | null;
          powers?: Database['public']['Enums']['space_power'][];
          requested_at?: string;
          role?: Database['public']['Enums']['space_member_role'];
          space_id?: string;
          status?: Database['public']['Enums']['space_member_status'];
          updated_at?: string;
          user_id?: string;
          welcome_seen_at?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'space_members_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'space_members_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      space_moderation_log: {
        Row: {
          action: string;
          by_platform: boolean;
          created_at: string;
          details: NonNullable<Json>;
          id: string;
          note: string | null;
          space_id: string;
          target_user_id: string | null;
          thread_id: string | null;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          action: string;
          by_platform?: boolean;
          created_at?: string;
          details?: NonNullable<Json>;
          id?: string;
          note?: string | null;
          space_id: string;
          target_user_id?: string | null;
          thread_id?: string | null;
          user_id: string;
        };
        Update: {
          action?: string;
          by_platform?: boolean;
          created_at?: string;
          details?: NonNullable<Json>;
          id?: string;
          note?: string | null;
          space_id?: string;
          target_user_id?: string | null;
          thread_id?: string | null;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'space_moderation_log_space_id_fkey';
            columns: ['space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'space_moderation_log_target_user_id_fkey';
            columns: ['target_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'space_moderation_log_thread_id_fkey';
            columns: ['thread_id'];
            isOneToOne: false;
            referencedRelation: 'forum_threads';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'space_moderation_log_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      spaces: {
        Row: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at: string | null;
          banner: Database['public']['Enums']['space_banner'];
          banner_picture_id: string | null;
          class_grade: number | null;
          class_points_on: boolean;
          created_at: string;
          crest_picture_id: string | null;
          deleted_at: string | null;
          description: string;
          handover_offered_at: string | null;
          handover_to_user_id: string | null;
          icon: string;
          id: string;
          joining: Database['public']['Enums']['space_joining'];
          kind: Database['public']['Enums']['space_kind'];
          locks_at: string | null;
          logo_picture_id: string | null;
          name: string;
          name_key: string;
          posting: Database['public']['Enums']['space_posting'];
          readers: Database['public']['Enums']['space_readers'];
          rules: string;
          school_name: string | null;
          slug: string;
          updated_at: string;
          user_id: string;
          welcome_note: string | null;
          check_certificate_class: undefined | null;
          space_acts_as_platform: boolean | null;
          space_card_visible: boolean | null;
          space_handover_json: Json | null;
          space_is_in_class: boolean | null;
          space_is_locked: boolean | null;
          space_json: Json | null;
          space_latest_activity: string | null;
          space_may_join: boolean | null;
          space_may_post: boolean | null;
          space_may_read: boolean | null;
          space_powers_of_caller: Database['public']['Enums']['space_power'][] | null;
          space_viewer_json: Json | null;
        };
        ComputedFields:
          | 'check_certificate_class'
          | 'space_acts_as_platform'
          | 'space_card_visible'
          | 'space_handover_json'
          | 'space_is_in_class'
          | 'space_is_locked'
          | 'space_json'
          | 'space_latest_activity'
          | 'space_may_join'
          | 'space_may_post'
          | 'space_may_read'
          | 'space_powers_of_caller'
          | 'space_viewer_json';
        Insert: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at?: string | null;
          banner?: Database['public']['Enums']['space_banner'];
          banner_picture_id?: string | null;
          class_grade?: number | null;
          class_points_on?: boolean;
          created_at?: string;
          crest_picture_id?: string | null;
          deleted_at?: string | null;
          description: string;
          handover_offered_at?: string | null;
          handover_to_user_id?: string | null;
          icon?: string;
          id?: string;
          joining?: Database['public']['Enums']['space_joining'];
          kind?: Database['public']['Enums']['space_kind'];
          locks_at?: string | null;
          logo_picture_id?: string | null;
          name: string;
          name_key: string;
          posting?: Database['public']['Enums']['space_posting'];
          readers?: Database['public']['Enums']['space_readers'];
          rules?: string;
          school_name?: string | null;
          slug: string;
          updated_at?: string;
          user_id: string;
          welcome_note?: string | null;
        };
        Update: {
          age_group?: Database['public']['Enums']['space_age_group'];
          archived_at?: string | null;
          banner?: Database['public']['Enums']['space_banner'];
          banner_picture_id?: string | null;
          class_grade?: number | null;
          class_points_on?: boolean;
          created_at?: string;
          crest_picture_id?: string | null;
          deleted_at?: string | null;
          description?: string;
          handover_offered_at?: string | null;
          handover_to_user_id?: string | null;
          icon?: string;
          id?: string;
          joining?: Database['public']['Enums']['space_joining'];
          kind?: Database['public']['Enums']['space_kind'];
          locks_at?: string | null;
          logo_picture_id?: string | null;
          name?: string;
          name_key?: string;
          posting?: Database['public']['Enums']['space_posting'];
          readers?: Database['public']['Enums']['space_readers'];
          rules?: string;
          school_name?: string | null;
          slug?: string;
          updated_at?: string;
          user_id?: string;
          welcome_note?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'spaces_banner_picture_id_fkey';
            columns: ['banner_picture_id'];
            isOneToOne: false;
            referencedRelation: 'picture_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'spaces_crest_picture_id_fkey';
            columns: ['crest_picture_id'];
            isOneToOne: false;
            referencedRelation: 'picture_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'spaces_handover_to_user_id_fkey';
            columns: ['handover_to_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'spaces_logo_picture_id_fkey';
            columns: ['logo_picture_id'];
            isOneToOne: false;
            referencedRelation: 'picture_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'spaces_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      sponsor_campaigns: {
        Row: {
          alt_en: string;
          alt_ro: string;
          category_slug: string | null;
          contest_id: string | null;
          created_at: string;
          discount_code: string;
          ends_on: string | null;
          id: string;
          link_url: string;
          name: string;
          picture_id: string | null;
          placement: Database['public']['Enums']['sponsor_placement'];
          review_checks: string[];
          review_note: string;
          reviewed_at: string | null;
          reviewer_user_id: string | null;
          sponsor_id: string;
          starts_on: string | null;
          state: Database['public']['Enums']['sponsor_campaign_state'];
          submitted_at: string | null;
          target_categories: string[];
          target_languages: string[];
          target_tags: string[];
          text_en: string;
          text_ro: string;
          updated_at: string;
          user_id: string | null;
          sponsor_campaign_is_live: boolean | null;
          sponsor_campaign_problems: string[] | null;
          sponsor_creative_problems: string[] | null;
        };
        ComputedFields:
          'sponsor_campaign_is_live' | 'sponsor_campaign_problems' | 'sponsor_creative_problems';
        Insert: {
          alt_en?: string;
          alt_ro?: string;
          category_slug?: string | null;
          contest_id?: string | null;
          created_at?: string;
          discount_code?: string;
          ends_on?: string | null;
          id?: string;
          link_url?: string;
          name?: string;
          picture_id?: string | null;
          placement: Database['public']['Enums']['sponsor_placement'];
          review_checks?: string[];
          review_note?: string;
          reviewed_at?: string | null;
          reviewer_user_id?: string | null;
          sponsor_id: string;
          starts_on?: string | null;
          state?: Database['public']['Enums']['sponsor_campaign_state'];
          submitted_at?: string | null;
          target_categories?: string[];
          target_languages?: string[];
          target_tags?: string[];
          text_en?: string;
          text_ro?: string;
          updated_at?: string;
          user_id?: string | null;
        };
        Update: {
          alt_en?: string;
          alt_ro?: string;
          category_slug?: string | null;
          contest_id?: string | null;
          created_at?: string;
          discount_code?: string;
          ends_on?: string | null;
          id?: string;
          link_url?: string;
          name?: string;
          picture_id?: string | null;
          placement?: Database['public']['Enums']['sponsor_placement'];
          review_checks?: string[];
          review_note?: string;
          reviewed_at?: string | null;
          reviewer_user_id?: string | null;
          sponsor_id?: string;
          starts_on?: string | null;
          state?: Database['public']['Enums']['sponsor_campaign_state'];
          submitted_at?: string | null;
          target_categories?: string[];
          target_languages?: string[];
          target_tags?: string[];
          text_en?: string;
          text_ro?: string;
          updated_at?: string;
          user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'sponsor_campaigns_category_slug_fkey';
            columns: ['category_slug'];
            isOneToOne: false;
            referencedRelation: 'categories';
            referencedColumns: ['slug'];
          },
          {
            foreignKeyName: 'sponsor_campaigns_contest_id_fkey';
            columns: ['contest_id'];
            isOneToOne: false;
            referencedRelation: 'contests';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'sponsor_campaigns_picture_id_fkey';
            columns: ['picture_id'];
            isOneToOne: false;
            referencedRelation: 'picture_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'sponsor_campaigns_reviewer_user_id_fkey';
            columns: ['reviewer_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'sponsor_campaigns_sponsor_id_fkey';
            columns: ['sponsor_id'];
            isOneToOne: false;
            referencedRelation: 'sponsors';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'sponsor_campaigns_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      sponsors: {
        Row: {
          archived_at: string | null;
          created_at: string;
          id: string;
          name: string;
          updated_at: string;
          user_id: string | null;
          website_url: string;
        };
        ComputedFields: never;
        Insert: {
          archived_at?: string | null;
          created_at?: string;
          id?: string;
          name: string;
          updated_at?: string;
          user_id?: string | null;
          website_url?: string;
        };
        Update: {
          archived_at?: string | null;
          created_at?: string;
          id?: string;
          name?: string;
          updated_at?: string;
          user_id?: string | null;
          website_url?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'sponsors_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      staff_custom_role_areas: {
        Row: {
          access: string;
          area: string;
          created_at: string;
          custom_role_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          access: string;
          area: string;
          created_at?: string;
          custom_role_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          access?: string;
          area?: string;
          created_at?: string;
          custom_role_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_custom_role_areas_custom_role_id_fkey';
            columns: ['custom_role_id'];
            isOneToOne: false;
            referencedRelation: 'staff_custom_roles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'staff_custom_role_areas_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      staff_custom_role_holders: {
        Row: {
          created_at: string;
          custom_role_id: string;
          granted_by_user_id: string | null;
          id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          custom_role_id: string;
          granted_by_user_id?: string | null;
          id?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          custom_role_id?: string;
          granted_by_user_id?: string | null;
          id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_custom_role_holders_custom_role_id_fkey';
            columns: ['custom_role_id'];
            isOneToOne: false;
            referencedRelation: 'staff_custom_roles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'staff_custom_role_holders_granted_by_user_id_fkey';
            columns: ['granted_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'staff_custom_role_holders_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      staff_custom_roles: {
        Row: {
          created_at: string;
          deleted_at: string | null;
          description: string;
          id: string;
          name: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          deleted_at?: string | null;
          description?: string;
          id?: string;
          name: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          deleted_at?: string | null;
          description?: string;
          id?: string;
          name?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_custom_roles_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      staff_interns: {
        Row: {
          created_at: string;
          id: string;
          marked_by_user_id: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          marked_by_user_id?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          marked_by_user_id?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_interns_marked_by_user_id_fkey';
            columns: ['marked_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'staff_interns_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      staff_languages: {
        Row: {
          created_at: string;
          id: string;
          language_code: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          language_code: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          language_code?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_languages_language_code_fkey';
            columns: ['language_code'];
            isOneToOne: false;
            referencedRelation: 'languages';
            referencedColumns: ['code'];
          },
          {
            foreignKeyName: 'staff_languages_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      staff_permissions: {
        Row: {
          created_at: string;
          granted_by_user_id: string | null;
          id: string;
          permission: Database['public']['Enums']['staff_permission'];
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          granted_by_user_id?: string | null;
          id?: string;
          permission: Database['public']['Enums']['staff_permission'];
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          granted_by_user_id?: string | null;
          id?: string;
          permission?: Database['public']['Enums']['staff_permission'];
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_permissions_granted_by_user_id_fkey';
            columns: ['granted_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'staff_permissions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      staff_preferences: {
        Row: {
          created_at: string;
          id: string;
          pinned_pages: string[];
          queue_keys_on: boolean;
          recent_records: NonNullable<Json>;
          record_sections: NonNullable<Json>;
          saved_views: NonNullable<Json>;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          pinned_pages?: string[];
          queue_keys_on?: boolean;
          recent_records?: NonNullable<Json>;
          record_sections?: NonNullable<Json>;
          saved_views?: NonNullable<Json>;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          pinned_pages?: string[];
          queue_keys_on?: boolean;
          recent_records?: NonNullable<Json>;
          record_sections?: NonNullable<Json>;
          saved_views?: NonNullable<Json>;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_preferences_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      staff_role_areas: {
        Row: {
          access: string;
          area: string;
          created_at: string;
          id: string;
          required_permission: Database['public']['Enums']['staff_permission'] | null;
          role: Database['public']['Enums']['staff_role'];
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          access: string;
          area: string;
          created_at?: string;
          id?: string;
          required_permission?: Database['public']['Enums']['staff_permission'] | null;
          role: Database['public']['Enums']['staff_role'];
          updated_at?: string;
        };
        Update: {
          access?: string;
          area?: string;
          created_at?: string;
          id?: string;
          required_permission?: Database['public']['Enums']['staff_permission'] | null;
          role?: Database['public']['Enums']['staff_role'];
          updated_at?: string;
        };
        Relationships: [];
      };
      staff_roles: {
        Row: {
          created_at: string;
          granted_by_user_id: string | null;
          id: string;
          role: Database['public']['Enums']['staff_role'];
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          granted_by_user_id?: string | null;
          id?: string;
          role: Database['public']['Enums']['staff_role'];
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          granted_by_user_id?: string | null;
          id?: string;
          role?: Database['public']['Enums']['staff_role'];
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_roles_granted_by_user_id_fkey';
            columns: ['granted_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'staff_roles_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      statements_of_reasons: {
        Row: {
          action: Database['public']['Enums']['statement_action'];
          appeal_until: string;
          automated_decision: boolean;
          automated_detection: boolean;
          case_id: string | null;
          created_at: string;
          facts: string | null;
          ground: Database['public']['Enums']['statement_ground'];
          ground_key: string;
          id: string;
          issued_at: string;
          item_summary: string | null;
          item_type: Database['public']['Enums']['reportable_type'] | null;
          kept_text_at: string | null;
          kept_text_words: string | null;
          language: string;
          machine_translated: boolean;
          reference: string;
          restriction_ends_at: string | null;
          sanction_id: string | null;
          story_id: string | null;
          updated_at: string;
          user_id: string;
          decider_of_statement: string | null;
          reopen_adult_story_of: undefined | null;
          statement_json: Json | null;
        };
        ComputedFields: 'decider_of_statement' | 'reopen_adult_story_of' | 'statement_json';
        Insert: {
          action: Database['public']['Enums']['statement_action'];
          appeal_until: string;
          automated_decision?: boolean;
          automated_detection?: boolean;
          case_id?: string | null;
          created_at?: string;
          facts?: string | null;
          ground: Database['public']['Enums']['statement_ground'];
          ground_key: string;
          id?: string;
          issued_at?: string;
          item_summary?: string | null;
          item_type?: Database['public']['Enums']['reportable_type'] | null;
          kept_text_at?: string | null;
          kept_text_words?: string | null;
          language: string;
          machine_translated?: boolean;
          reference: string;
          restriction_ends_at?: string | null;
          sanction_id?: string | null;
          story_id?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          action?: Database['public']['Enums']['statement_action'];
          appeal_until?: string;
          automated_decision?: boolean;
          automated_detection?: boolean;
          case_id?: string | null;
          created_at?: string;
          facts?: string | null;
          ground?: Database['public']['Enums']['statement_ground'];
          ground_key?: string;
          id?: string;
          issued_at?: string;
          item_summary?: string | null;
          item_type?: Database['public']['Enums']['reportable_type'] | null;
          kept_text_at?: string | null;
          kept_text_words?: string | null;
          language?: string;
          machine_translated?: boolean;
          reference?: string;
          restriction_ends_at?: string | null;
          sanction_id?: string | null;
          story_id?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'statements_of_reasons_case_id_fkey';
            columns: ['case_id'];
            isOneToOne: false;
            referencedRelation: 'cases';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'statements_of_reasons_sanction_id_fkey';
            columns: ['sanction_id'];
            isOneToOne: false;
            referencedRelation: 'sanctions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'statements_of_reasons_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'statements_of_reasons_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      stories: {
        Row: {
          ai_disclosure: Database['public']['Enums']['ai_disclosure'];
          ai_undisclosed_labelled_at: string | null;
          blurb: string;
          card_colour: string | null;
          category_id: string;
          class_only: boolean;
          class_space_id: string | null;
          classic_author_id: string | null;
          comment_audience: string;
          comments_enabled: boolean;
          comments_paused_until: string | null;
          completion_status: Database['public']['Enums']['completion_status'];
          content_note: string;
          context_note: string | null;
          context_note_views: NonNullable<Json>;
          cover_accent: string | null;
          cover_background: string | null;
          cover_design: string | null;
          cover_hidden_at: string | null;
          cover_kind: Database['public']['Enums']['cover_kind'];
          cover_square_path: string | null;
          cover_style: Database['public']['Enums']['cover_style'];
          cover_tall_path: string | null;
          cover_title_font: Database['public']['Enums']['cover_title_font'];
          created_at: string;
          deals_with_abuse_or_coercion: boolean;
          deleted_at: string | null;
          edition_of_story_id: string | null;
          first_published_at: string | null;
          first_published_year: number | null;
          genre_slugs: string[];
          hidden_in_countries: string[];
          id: string;
          is_app_only: boolean;
          is_fan_fiction: boolean;
          is_parody: boolean;
          language_code: string;
          last_chapter_published_at: string | null;
          mature_content: boolean;
          mood_slugs: string[];
          picture_sharing_enabled: boolean;
          play_cast: NonNullable<Json>;
          quote_cards_enabled: boolean;
          rank_badge_tag_ids: string[] | null;
          rating: Database['public']['Enums']['story_rating'];
          rating_reasons: Database['public']['Enums']['story_rating_reason'][];
          set_in_countries: string[];
          slug: string;
          title: string;
          title_hidden_at: string | null;
          updated_at: string;
          user_id: string;
          visibility: Database['public']['Enums']['story_visibility'];
          writing_prompt_id: string | null;
          admin_story_cover_json: Json | null;
          admin_story_row: Json | null;
          admin_story_settings_json: Json | null;
          admin_story_status: string | null;
          comment_pause_json: Json | null;
          edition_is_original: boolean | null;
          edition_is_readable: boolean | null;
          guess_game_picks_now: {
            agreed_at: string;
            chapter_code: string;
            chapter_id: string;
            chapter_position: number;
            chapter_title: string;
            paragraph_key: string;
            passage: string;
            place: number;
          } | null;
          guess_game_story_fits: boolean | null;
          historical_document_json: Json | null;
          link_card_cover_is_plain: boolean | null;
          link_card_own_cover: Json | null;
          mature_gate_for: string | null;
          running_comment_pause: string | null;
          story_as_shown: {
            ai_disclosure: Database['public']['Enums']['ai_disclosure'];
            ai_undisclosed_labelled_at: string | null;
            blurb: string;
            card_colour: string | null;
            category_id: string;
            class_only: boolean;
            class_space_id: string | null;
            classic_author_id: string | null;
            comment_audience: string;
            comments_enabled: boolean;
            comments_paused_until: string | null;
            completion_status: Database['public']['Enums']['completion_status'];
            content_note: string;
            context_note: string | null;
            context_note_views: NonNullable<Json>;
            cover_accent: string | null;
            cover_background: string | null;
            cover_design: string | null;
            cover_hidden_at: string | null;
            cover_kind: Database['public']['Enums']['cover_kind'];
            cover_square_path: string | null;
            cover_style: Database['public']['Enums']['cover_style'];
            cover_tall_path: string | null;
            cover_title_font: Database['public']['Enums']['cover_title_font'];
            created_at: string;
            deals_with_abuse_or_coercion: boolean;
            deleted_at: string | null;
            edition_of_story_id: string | null;
            first_published_at: string | null;
            first_published_year: number | null;
            genre_slugs: string[];
            hidden_in_countries: string[];
            id: string;
            is_app_only: boolean;
            is_fan_fiction: boolean;
            is_parody: boolean;
            language_code: string;
            last_chapter_published_at: string | null;
            mature_content: boolean;
            mood_slugs: string[];
            picture_sharing_enabled: boolean;
            play_cast: NonNullable<Json>;
            quote_cards_enabled: boolean;
            rank_badge_tag_ids: string[] | null;
            rating: Database['public']['Enums']['story_rating'];
            rating_reasons: Database['public']['Enums']['story_rating_reason'][];
            set_in_countries: string[];
            slug: string;
            title: string;
            title_hidden_at: string | null;
            updated_at: string;
            user_id: string;
            visibility: Database['public']['Enums']['story_visibility'];
            writing_prompt_id: string | null;
          } | null;
          story_edition_json: Json | null;
          story_prompt_json: Json | null;
          story_public_editions: Json | null;
        };
        ComputedFields:
          | 'admin_story_cover_json'
          | 'admin_story_row'
          | 'admin_story_settings_json'
          | 'admin_story_status'
          | 'comment_pause_json'
          | 'edition_is_original'
          | 'edition_is_readable'
          | 'guess_game_picks_now'
          | 'guess_game_story_fits'
          | 'historical_document_json'
          | 'link_card_cover_is_plain'
          | 'link_card_own_cover'
          | 'mature_gate_for'
          | 'running_comment_pause'
          | 'story_as_shown'
          | 'story_edition_json'
          | 'story_prompt_json'
          | 'story_public_editions';
        Insert: {
          ai_disclosure?: Database['public']['Enums']['ai_disclosure'];
          ai_undisclosed_labelled_at?: string | null;
          blurb?: string;
          card_colour?: string | null;
          category_id: string;
          class_only?: boolean;
          class_space_id?: string | null;
          classic_author_id?: string | null;
          comment_audience?: string;
          comments_enabled?: boolean;
          comments_paused_until?: string | null;
          completion_status?: Database['public']['Enums']['completion_status'];
          content_note?: string;
          context_note?: string | null;
          context_note_views?: NonNullable<Json>;
          cover_accent?: string | null;
          cover_background?: string | null;
          cover_design?: string | null;
          cover_hidden_at?: string | null;
          cover_kind?: Database['public']['Enums']['cover_kind'];
          cover_square_path?: string | null;
          cover_style?: Database['public']['Enums']['cover_style'];
          cover_tall_path?: string | null;
          cover_title_font?: Database['public']['Enums']['cover_title_font'];
          created_at?: string;
          deals_with_abuse_or_coercion?: boolean;
          deleted_at?: string | null;
          edition_of_story_id?: string | null;
          first_published_at?: string | null;
          first_published_year?: number | null;
          genre_slugs?: string[];
          hidden_in_countries?: string[];
          id?: string;
          is_app_only?: boolean;
          is_fan_fiction?: boolean;
          is_parody?: boolean;
          language_code: string;
          last_chapter_published_at?: string | null;
          mature_content?: boolean;
          mood_slugs?: string[];
          picture_sharing_enabled?: boolean;
          play_cast?: NonNullable<Json>;
          quote_cards_enabled?: boolean;
          rank_badge_tag_ids?: string[] | null;
          rating: Database['public']['Enums']['story_rating'];
          rating_reasons?: Database['public']['Enums']['story_rating_reason'][];
          set_in_countries?: string[];
          slug: string;
          title: string;
          title_hidden_at?: string | null;
          updated_at?: string;
          user_id: string;
          visibility?: Database['public']['Enums']['story_visibility'];
          writing_prompt_id?: string | null;
        };
        Update: {
          ai_disclosure?: Database['public']['Enums']['ai_disclosure'];
          ai_undisclosed_labelled_at?: string | null;
          blurb?: string;
          card_colour?: string | null;
          category_id?: string;
          class_only?: boolean;
          class_space_id?: string | null;
          classic_author_id?: string | null;
          comment_audience?: string;
          comments_enabled?: boolean;
          comments_paused_until?: string | null;
          completion_status?: Database['public']['Enums']['completion_status'];
          content_note?: string;
          context_note?: string | null;
          context_note_views?: NonNullable<Json>;
          cover_accent?: string | null;
          cover_background?: string | null;
          cover_design?: string | null;
          cover_hidden_at?: string | null;
          cover_kind?: Database['public']['Enums']['cover_kind'];
          cover_square_path?: string | null;
          cover_style?: Database['public']['Enums']['cover_style'];
          cover_tall_path?: string | null;
          cover_title_font?: Database['public']['Enums']['cover_title_font'];
          created_at?: string;
          deals_with_abuse_or_coercion?: boolean;
          deleted_at?: string | null;
          edition_of_story_id?: string | null;
          first_published_at?: string | null;
          first_published_year?: number | null;
          genre_slugs?: string[];
          hidden_in_countries?: string[];
          id?: string;
          is_app_only?: boolean;
          is_fan_fiction?: boolean;
          is_parody?: boolean;
          language_code?: string;
          last_chapter_published_at?: string | null;
          mature_content?: boolean;
          mood_slugs?: string[];
          picture_sharing_enabled?: boolean;
          play_cast?: NonNullable<Json>;
          quote_cards_enabled?: boolean;
          rank_badge_tag_ids?: string[] | null;
          rating?: Database['public']['Enums']['story_rating'];
          rating_reasons?: Database['public']['Enums']['story_rating_reason'][];
          set_in_countries?: string[];
          slug?: string;
          title?: string;
          title_hidden_at?: string | null;
          updated_at?: string;
          user_id?: string;
          visibility?: Database['public']['Enums']['story_visibility'];
          writing_prompt_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'stories_category_id_fkey';
            columns: ['category_id'];
            isOneToOne: false;
            referencedRelation: 'categories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'stories_class_space_id_fkey';
            columns: ['class_space_id'];
            isOneToOne: false;
            referencedRelation: 'spaces';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'stories_classic_author_id_fkey';
            columns: ['classic_author_id'];
            isOneToOne: false;
            referencedRelation: 'classic_authors';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'stories_edition_of_story_id_fkey';
            columns: ['edition_of_story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'stories_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'stories_writing_prompt_id_fkey';
            columns: ['writing_prompt_id'];
            isOneToOne: false;
            referencedRelation: 'writing_prompts';
            referencedColumns: ['id'];
          },
        ];
      };
      story_archives: {
        Row: {
          archived_at: string;
          birth_year: number | null;
          created_at: string;
          delete_after: string;
          email_hash: string;
          handle: string;
          id: string;
          pen_name: string | null;
          story: NonNullable<Json>;
          title: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          archived_at?: string;
          birth_year?: number | null;
          created_at?: string;
          delete_after: string;
          email_hash: string;
          handle: string;
          id?: string;
          pen_name?: string | null;
          story: NonNullable<Json>;
          title: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          archived_at?: string;
          birth_year?: number | null;
          created_at?: string;
          delete_after?: string;
          email_hash?: string;
          handle?: string;
          id?: string;
          pen_name?: string | null;
          story?: NonNullable<Json>;
          title?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_archives_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_bible_entries: {
        Row: {
          body: string;
          created_at: string;
          id: string;
          is_private: boolean;
          section_id: string;
          series_id: string | null;
          show_from_chapter_id: string | null;
          story_id: string;
          tags: string[];
          title: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          body?: string;
          created_at?: string;
          id?: string;
          is_private?: boolean;
          section_id: string;
          series_id?: string | null;
          show_from_chapter_id?: string | null;
          story_id: string;
          tags?: string[];
          title: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          body?: string;
          created_at?: string;
          id?: string;
          is_private?: boolean;
          section_id?: string;
          series_id?: string | null;
          show_from_chapter_id?: string | null;
          story_id?: string;
          tags?: string[];
          title?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_bible_entries_section_id_fkey';
            columns: ['section_id'];
            isOneToOne: false;
            referencedRelation: 'story_bible_sections';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_bible_entries_series_id_fkey';
            columns: ['series_id'];
            isOneToOne: false;
            referencedRelation: 'story_series';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_bible_entries_show_from_chapter_id_fkey';
            columns: ['show_from_chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_bible_entries_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'story_bible_entries_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_bible_sections: {
        Row: {
          created_at: string;
          id: string;
          is_private: boolean;
          name: string;
          position: number;
          preset: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          is_private?: boolean;
          name?: string;
          position: number;
          preset?: string | null;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          is_private?: boolean;
          name?: string;
          position?: number;
          preset?: string | null;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_bible_sections_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'story_bible_sections_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_character_fields: {
        Row: {
          created_at: string;
          hidden_at: string | null;
          id: string;
          name: string;
          own_group: string | null;
          position: number;
          sheet_group: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          hidden_at?: string | null;
          id?: string;
          name: string;
          own_group?: string | null;
          position: number;
          sheet_group?: string | null;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          hidden_at?: string | null;
          id?: string;
          name?: string;
          own_group?: string | null;
          position?: number;
          sheet_group?: string | null;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_character_fields_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'story_character_fields_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_character_relationships: {
        Row: {
          cousin_degree: number | null;
          cousin_removed: number | null;
          created_at: string;
          custom_label: string;
          from_character_id: string;
          id: string;
          is_private: boolean;
          kind: string;
          note: string;
          reverse_label: string;
          series_id: string | null;
          show_from_chapter_id: string | null;
          story_id: string;
          to_character_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          cousin_degree?: number | null;
          cousin_removed?: number | null;
          created_at?: string;
          custom_label?: string;
          from_character_id: string;
          id?: string;
          is_private?: boolean;
          kind: string;
          note?: string;
          reverse_label?: string;
          series_id?: string | null;
          show_from_chapter_id?: string | null;
          story_id: string;
          to_character_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          cousin_degree?: number | null;
          cousin_removed?: number | null;
          created_at?: string;
          custom_label?: string;
          from_character_id?: string;
          id?: string;
          is_private?: boolean;
          kind?: string;
          note?: string;
          reverse_label?: string;
          series_id?: string | null;
          show_from_chapter_id?: string | null;
          story_id?: string;
          to_character_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_character_relationships_from_character_id_fkey';
            columns: ['from_character_id'];
            isOneToOne: false;
            referencedRelation: 'story_characters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_character_relationships_series_id_fkey';
            columns: ['series_id'];
            isOneToOne: false;
            referencedRelation: 'story_series';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_character_relationships_show_from_chapter_id_fkey';
            columns: ['show_from_chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_character_relationships_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'story_character_relationships_to_character_id_fkey';
            columns: ['to_character_id'];
            isOneToOne: false;
            referencedRelation: 'story_characters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_character_relationships_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_characters: {
        Row: {
          created_at: string;
          custom_values: NonNullable<Json>;
          first_appearance_chapter_id: string | null;
          gender: string | null;
          id: string;
          is_private: boolean;
          map_x: number | null;
          map_y: number | null;
          name: string;
          picture_alt: string;
          picture_id: string | null;
          public_sheet_parts: string[];
          role: string;
          series_id: string | null;
          sheet: NonNullable<Json>;
          show_from_chapter_id: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
          character_json: Json | null;
          character_link_names: string[] | null;
        };
        ComputedFields: 'character_json' | 'character_link_names';
        Insert: {
          created_at?: string;
          custom_values?: NonNullable<Json>;
          first_appearance_chapter_id?: string | null;
          gender?: string | null;
          id?: string;
          is_private?: boolean;
          map_x?: number | null;
          map_y?: number | null;
          name: string;
          picture_alt?: string;
          picture_id?: string | null;
          public_sheet_parts?: string[];
          role?: string;
          series_id?: string | null;
          sheet?: NonNullable<Json>;
          show_from_chapter_id?: string | null;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          custom_values?: NonNullable<Json>;
          first_appearance_chapter_id?: string | null;
          gender?: string | null;
          id?: string;
          is_private?: boolean;
          map_x?: number | null;
          map_y?: number | null;
          name?: string;
          picture_alt?: string;
          picture_id?: string | null;
          public_sheet_parts?: string[];
          role?: string;
          series_id?: string | null;
          sheet?: NonNullable<Json>;
          show_from_chapter_id?: string | null;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_characters_first_appearance_chapter_id_fkey';
            columns: ['first_appearance_chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_characters_picture_id_fkey';
            columns: ['picture_id'];
            isOneToOne: false;
            referencedRelation: 'picture_checks';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_characters_series_id_fkey';
            columns: ['series_id'];
            isOneToOne: false;
            referencedRelation: 'story_series';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_characters_show_from_chapter_id_fkey';
            columns: ['show_from_chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_characters_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'story_characters_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_country_scores: {
        Row: {
          computed_at: string;
          country_code: string;
          created_at: string;
          score: number;
          story_id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          computed_at?: string;
          country_code: string;
          created_at?: string;
          score?: number;
          story_id: string;
          updated_at?: string;
        };
        Update: {
          computed_at?: string;
          country_code?: string;
          created_at?: string;
          score?: number;
          story_id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_country_scores_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
        ];
      };
      story_events: {
        Row: {
          created_at: string;
          description: string;
          display_date: string;
          id: string;
          is_private: boolean;
          show_from_chapter_id: string | null;
          sort_value: number;
          story_id: string;
          title: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          description?: string;
          display_date?: string;
          id?: string;
          is_private?: boolean;
          show_from_chapter_id?: string | null;
          sort_value: number;
          story_id: string;
          title: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          description?: string;
          display_date?: string;
          id?: string;
          is_private?: boolean;
          show_from_chapter_id?: string | null;
          sort_value?: number;
          story_id?: string;
          title?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_events_show_from_chapter_id_fkey';
            columns: ['show_from_chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_events_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'story_events_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_ideas: {
        Row: {
          body: string;
          created_at: string;
          done_at: string | null;
          id: string;
          kind: string;
          outcome: string;
          series_id: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          body: string;
          created_at?: string;
          done_at?: string | null;
          id?: string;
          kind?: string;
          outcome?: string;
          series_id?: string | null;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          body?: string;
          created_at?: string;
          done_at?: string | null;
          id?: string;
          kind?: string;
          outcome?: string;
          series_id?: string | null;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_ideas_series_id_fkey';
            columns: ['series_id'];
            isOneToOne: false;
            referencedRelation: 'story_series';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_ideas_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'story_ideas_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_likes: {
        Row: {
          created_at: string;
          id: string;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_likes_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_likes_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_marketing: {
        Row: {
          back_cover_blurb: string;
          comparable_titles: string;
          created_at: string;
          hooks_keywords: string;
          launch_notes: string;
          own_details: NonNullable<Json>;
          query_pitch: string;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          back_cover_blurb?: string;
          comparable_titles?: string;
          created_at?: string;
          hooks_keywords?: string;
          launch_notes?: string;
          own_details?: NonNullable<Json>;
          query_pitch?: string;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          back_cover_blurb?: string;
          comparable_titles?: string;
          created_at?: string;
          hooks_keywords?: string;
          launch_notes?: string;
          own_details?: NonNullable<Json>;
          query_pitch?: string;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_marketing_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: true;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'story_marketing_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_missing_parts: {
        Row: {
          after_position: number;
          created_at: string;
          id: string;
          sequence: number;
          story_id: string;
          title: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          after_position: number;
          created_at?: string;
          id?: string;
          sequence: number;
          story_id: string;
          title: string;
          updated_at?: string;
        };
        Update: {
          after_position?: number;
          created_at?: string;
          id?: string;
          sequence?: number;
          story_id?: string;
          title?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_missing_parts_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
        ];
      };
      story_pairs: {
        Row: {
          counted_at: string;
          created_at: string;
          paired_story_id: string;
          readers: number;
          story_id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          counted_at?: string;
          created_at?: string;
          paired_story_id: string;
          readers: number;
          story_id: string;
          updated_at?: string;
        };
        Update: {
          counted_at?: string;
          created_at?: string;
          paired_story_id?: string;
          readers?: number;
          story_id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_pairs_paired_story_id_fkey';
            columns: ['paired_story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_pairs_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
        ];
      };
      story_plan_acts: {
        Row: {
          created_at: string;
          id: string;
          name: string;
          position: number;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          name: string;
          position: number;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          name?: string;
          position?: number;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_plan_acts_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'story_plans';
            referencedColumns: ['story_id'];
          },
          {
            foreignKeyName: 'story_plan_acts_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_plans: {
        Row: {
          added_areas: string[];
          created_at: string;
          linked_project_label: string;
          linked_project_url: string;
          logline: string;
          poem_kind: string;
          public_areas: string[];
          publishing_route: string;
          relationship_colours: NonNullable<Json>;
          series_name: string;
          story_id: string;
          target_unit: string;
          updated_at: string;
          user_id: string;
          word_target: number;
          writing_status: string;
        };
        ComputedFields: never;
        Insert: {
          added_areas?: string[];
          created_at?: string;
          linked_project_label?: string;
          linked_project_url?: string;
          logline?: string;
          poem_kind?: string;
          public_areas?: string[];
          publishing_route?: string;
          relationship_colours?: NonNullable<Json>;
          series_name?: string;
          story_id: string;
          target_unit?: string;
          updated_at?: string;
          user_id: string;
          word_target?: number;
          writing_status?: string;
        };
        Update: {
          added_areas?: string[];
          created_at?: string;
          linked_project_label?: string;
          linked_project_url?: string;
          logline?: string;
          poem_kind?: string;
          public_areas?: string[];
          publishing_route?: string;
          relationship_colours?: NonNullable<Json>;
          series_name?: string;
          story_id?: string;
          target_unit?: string;
          updated_at?: string;
          user_id?: string;
          word_target?: number;
          writing_status?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_plans_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: true;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_plans_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_rank_snapshots: {
        Row: {
          created_at: string;
          rank: number;
          score: number;
          snapshot_on: string;
          story_id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          rank: number;
          score: number;
          snapshot_on: string;
          story_id: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          rank?: number;
          score?: number;
          snapshot_on?: string;
          story_id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_rank_snapshots_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
        ];
      };
      story_restrictions: {
        Row: {
          created_at: string;
          id: string;
          lifted_at: string | null;
          lifted_by_user_id: string | null;
          reason: string;
          restricted_by_user_id: string;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          lifted_at?: string | null;
          lifted_by_user_id?: string | null;
          reason: string;
          restricted_by_user_id: string;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          lifted_at?: string | null;
          lifted_by_user_id?: string | null;
          reason?: string;
          restricted_by_user_id?: string;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_restrictions_lifted_by_user_id_fkey';
            columns: ['lifted_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_restrictions_restricted_by_user_id_fkey';
            columns: ['restricted_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_restrictions_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_restrictions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_revisions: {
        Row: {
          after_values: NonNullable<Json>;
          audit_log_id: string | null;
          before_values: NonNullable<Json>;
          change_kind: string;
          changed_by_user_id: string;
          chapter_id: string | null;
          created_at: string;
          id: string;
          reason_code: string;
          reason_text: string;
          restores_revision_id: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          after_values: NonNullable<Json>;
          audit_log_id?: string | null;
          before_values: NonNullable<Json>;
          change_kind: string;
          changed_by_user_id: string;
          chapter_id?: string | null;
          created_at?: string;
          id?: string;
          reason_code: string;
          reason_text: string;
          restores_revision_id?: string | null;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          after_values?: NonNullable<Json>;
          audit_log_id?: string | null;
          before_values?: NonNullable<Json>;
          change_kind?: string;
          changed_by_user_id?: string;
          chapter_id?: string | null;
          created_at?: string;
          id?: string;
          reason_code?: string;
          reason_text?: string;
          restores_revision_id?: string | null;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_revisions_changed_by_user_id_fkey';
            columns: ['changed_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_revisions_chapter_id_fkey';
            columns: ['chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_revisions_restores_revision_id_fkey';
            columns: ['restores_revision_id'];
            isOneToOne: false;
            referencedRelation: 'story_revisions';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_revisions_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_revisions_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_row_entries: {
        Row: {
          category_slug: string;
          completion_status: Database['public']['Enums']['completion_status'];
          created_at: string;
          first_edition_id: string;
          first_published_at: string | null;
          has_other_editions: boolean;
          hidden_in_countries: string[];
          is_classic: boolean;
          language_code: string;
          last_chapter_published_at: string | null;
          rating: Database['public']['Enums']['story_rating'];
          score: number;
          slug: string;
          story_created_at: string;
          story_id: string;
          updated_at: string;
          writer_user_id: string;
        };
        ComputedFields: never;
        Insert: {
          category_slug: string;
          completion_status: Database['public']['Enums']['completion_status'];
          created_at?: string;
          first_edition_id: string;
          first_published_at?: string | null;
          has_other_editions: boolean;
          hidden_in_countries: string[];
          is_classic: boolean;
          language_code: string;
          last_chapter_published_at?: string | null;
          rating: Database['public']['Enums']['story_rating'];
          score: number;
          slug: string;
          story_created_at: string;
          story_id: string;
          updated_at?: string;
          writer_user_id: string;
        };
        Update: {
          category_slug?: string;
          completion_status?: Database['public']['Enums']['completion_status'];
          created_at?: string;
          first_edition_id?: string;
          first_published_at?: string | null;
          has_other_editions?: boolean;
          hidden_in_countries?: string[];
          is_classic?: boolean;
          language_code?: string;
          last_chapter_published_at?: string | null;
          rating?: Database['public']['Enums']['story_rating'];
          score?: number;
          slug?: string;
          story_created_at?: string;
          story_id?: string;
          updated_at?: string;
          writer_user_id?: string;
        };
        Relationships: [];
      };
      story_row_refreshes: {
        Row: {
          created_at: string;
          is_only_line: boolean;
          line_count: number;
          refreshed_at: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          is_only_line?: boolean;
          line_count: number;
          refreshed_at: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          is_only_line?: boolean;
          line_count?: number;
          refreshed_at?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      story_scores: {
        Row: {
          computed_at: string;
          created_at: string;
          score: number;
          story_id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          computed_at?: string;
          created_at?: string;
          score?: number;
          story_id: string;
          updated_at?: string;
        };
        Update: {
          computed_at?: string;
          created_at?: string;
          score?: number;
          story_id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_scores_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: true;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
        ];
      };
      story_search_documents: {
        Row: {
          created_at: string;
          document: unknown;
          meaning: unknown;
          meaning_stale: boolean;
          search_text: string;
          story_id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          document?: unknown;
          meaning?: unknown;
          meaning_stale?: boolean;
          search_text?: string;
          story_id: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          document?: unknown;
          meaning?: unknown;
          meaning_stale?: boolean;
          search_text?: string;
          story_id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_search_documents_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: true;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
        ];
      };
      story_search_waiting: {
        Row: {
          created_at: string;
          story_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          story_id: string;
        };
        Update: {
          created_at?: string;
          story_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_search_waiting_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: true;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
        ];
      };
      story_search_words: {
        Row: {
          created_at: string;
          story_id: string;
          updated_at: string;
          word: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          story_id: string;
          updated_at?: string;
          word: string;
        };
        Update: {
          created_at?: string;
          story_id?: string;
          updated_at?: string;
          word?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_search_words_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
        ];
      };
      story_series: {
        Row: {
          created_at: string;
          id: string;
          name: string;
          shows_on_reader_page: boolean;
          slug: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          name: string;
          shows_on_reader_page?: boolean;
          slug: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          name?: string;
          shows_on_reader_page?: boolean;
          slug?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_series_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_series_item_uses: {
        Row: {
          created_at: string;
          first_appearance_chapter_id: string | null;
          id: string;
          item_id: string;
          item_kind: string;
          map_x: number | null;
          map_y: number | null;
          series_id: string;
          show_from_chapter_id: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          first_appearance_chapter_id?: string | null;
          id?: string;
          item_id: string;
          item_kind: string;
          map_x?: number | null;
          map_y?: number | null;
          series_id: string;
          show_from_chapter_id?: string | null;
          story_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          first_appearance_chapter_id?: string | null;
          id?: string;
          item_id?: string;
          item_kind?: string;
          map_x?: number | null;
          map_y?: number | null;
          series_id?: string;
          show_from_chapter_id?: string | null;
          story_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_series_item_uses_first_appearance_chapter_id_fkey';
            columns: ['first_appearance_chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_series_item_uses_series_id_fkey';
            columns: ['series_id'];
            isOneToOne: false;
            referencedRelation: 'story_series';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_series_item_uses_show_from_chapter_id_fkey';
            columns: ['show_from_chapter_id'];
            isOneToOne: false;
            referencedRelation: 'chapters';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_series_item_uses_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_series_item_uses_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_series_stories: {
        Row: {
          created_at: string;
          position: number;
          series_id: string;
          story_id: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          position: number;
          series_id: string;
          story_id: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          position?: number;
          series_id?: string;
          story_id?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_series_stories_series_id_fkey';
            columns: ['series_id'];
            isOneToOne: false;
            referencedRelation: 'story_series';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_series_stories_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: true;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_series_stories_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      story_tags: {
        Row: {
          created_at: string;
          story_id: string;
          tag_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          story_id: string;
          tag_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          story_id?: string;
          tag_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'story_tags_story_id_fkey';
            columns: ['story_id'];
            isOneToOne: false;
            referencedRelation: 'stories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_tags_tag_id_fkey';
            columns: ['tag_id'];
            isOneToOne: false;
            referencedRelation: 'tags';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'story_tags_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      submission_calls: {
        Row: {
          closes_on: string;
          created_at: string;
          deleted_at: string | null;
          details_en: string;
          details_ro: string;
          id: string;
          is_paid: boolean;
          link_url: string;
          title_en: string;
          title_ro: string;
          updated_at: string;
          updated_by_user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          closes_on: string;
          created_at?: string;
          deleted_at?: string | null;
          details_en: string;
          details_ro: string;
          id?: string;
          is_paid?: boolean;
          link_url: string;
          title_en: string;
          title_ro: string;
          updated_at?: string;
          updated_by_user_id?: string | null;
        };
        Update: {
          closes_on?: string;
          created_at?: string;
          deleted_at?: string | null;
          details_en?: string;
          details_ro?: string;
          id?: string;
          is_paid?: boolean;
          link_url?: string;
          title_en?: string;
          title_ro?: string;
          updated_at?: string;
          updated_by_user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'submission_calls_updated_by_user_id_fkey';
            columns: ['updated_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      support_canned_replies: {
        Row: {
          body_en: string;
          body_ro: string;
          created_at: string;
          deleted_at: string | null;
          id: string;
          other_languages: NonNullable<Json>;
          title: string;
          updated_at: string;
          updated_by_user_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          body_en: string;
          body_ro: string;
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          other_languages?: NonNullable<Json>;
          title: string;
          updated_at?: string;
          updated_by_user_id?: string | null;
        };
        Update: {
          body_en?: string;
          body_ro?: string;
          created_at?: string;
          deleted_at?: string | null;
          id?: string;
          other_languages?: NonNullable<Json>;
          title?: string;
          updated_at?: string;
          updated_by_user_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'support_canned_replies_updated_by_user_id_fkey';
            columns: ['updated_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      support_ticket_emails: {
        Row: {
          attempts: number;
          claimed_at: string | null;
          created_at: string;
          id: string;
          kind: string;
          message_id: string | null;
          message_token: string;
          sent_at: string | null;
          ticket_id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          attempts?: number;
          claimed_at?: string | null;
          created_at?: string;
          id?: string;
          kind: string;
          message_id?: string | null;
          message_token?: string;
          sent_at?: string | null;
          ticket_id: string;
          updated_at?: string;
        };
        Update: {
          attempts?: number;
          claimed_at?: string | null;
          created_at?: string;
          id?: string;
          kind?: string;
          message_id?: string | null;
          message_token?: string;
          sent_at?: string | null;
          ticket_id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'support_ticket_emails_message_id_fkey';
            columns: ['message_id'];
            isOneToOne: false;
            referencedRelation: 'support_ticket_messages';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'support_ticket_emails_ticket_id_fkey';
            columns: ['ticket_id'];
            isOneToOne: false;
            referencedRelation: 'support_tickets';
            referencedColumns: ['id'];
          },
        ];
      };
      support_ticket_events: {
        Row: {
          actor_user_id: string | null;
          change: string;
          created_at: string;
          id: string;
          ticket_id: string;
          updated_at: string;
          value_after: Json | null;
          value_before: Json | null;
        };
        ComputedFields: never;
        Insert: {
          actor_user_id?: string | null;
          change: string;
          created_at?: string;
          id?: string;
          ticket_id: string;
          updated_at?: string;
          value_after?: Json | null;
          value_before?: Json | null;
        };
        Update: {
          actor_user_id?: string | null;
          change?: string;
          created_at?: string;
          id?: string;
          ticket_id?: string;
          updated_at?: string;
          value_after?: Json | null;
          value_before?: Json | null;
        };
        Relationships: [
          {
            foreignKeyName: 'support_ticket_events_actor_user_id_fkey';
            columns: ['actor_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'support_ticket_events_ticket_id_fkey';
            columns: ['ticket_id'];
            isOneToOne: false;
            referencedRelation: 'support_tickets';
            referencedColumns: ['id'];
          },
        ];
      };
      support_ticket_messages: {
        Row: {
          author_user_id: string | null;
          body: string;
          channel: Database['public']['Enums']['support_ticket_channel'];
          created_at: string;
          email_message_id: string | null;
          id: string;
          is_automatic: boolean;
          kind: Database['public']['Enums']['support_message_kind'];
          ticket_id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          author_user_id?: string | null;
          body: string;
          channel: Database['public']['Enums']['support_ticket_channel'];
          created_at?: string;
          email_message_id?: string | null;
          id?: string;
          is_automatic?: boolean;
          kind: Database['public']['Enums']['support_message_kind'];
          ticket_id: string;
          updated_at?: string;
        };
        Update: {
          author_user_id?: string | null;
          body?: string;
          channel?: Database['public']['Enums']['support_ticket_channel'];
          created_at?: string;
          email_message_id?: string | null;
          id?: string;
          is_automatic?: boolean;
          kind?: Database['public']['Enums']['support_message_kind'];
          ticket_id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'support_ticket_messages_author_user_id_fkey';
            columns: ['author_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'support_ticket_messages_ticket_id_fkey';
            columns: ['ticket_id'];
            isOneToOne: false;
            referencedRelation: 'support_tickets';
            referencedColumns: ['id'];
          },
        ];
      };
      support_tickets: {
        Row: {
          assigned_to_user_id: string | null;
          category: Database['public']['Enums']['support_ticket_category'];
          channel: Database['public']['Enums']['support_ticket_channel'];
          close_reason: Database['public']['Enums']['support_ticket_close_reason'] | null;
          closed_at: string | null;
          created_at: string;
          first_replied_at: string | null;
          follow_up_of_ticket_id: string | null;
          id: string;
          is_spam: boolean;
          language: string;
          last_message_at: string;
          marked_spam_at: string | null;
          merged_into_ticket_id: string | null;
          number: number;
          priority: Database['public']['Enums']['support_ticket_priority'];
          requester_email: string | null;
          requester_user_id: string | null;
          solved_at: string | null;
          status: Database['public']['Enums']['support_ticket_status'];
          subject: string;
          tags: string[];
          updated_at: string;
          support_ticket_address: string | null;
        };
        ComputedFields: 'support_ticket_address';
        Insert: {
          assigned_to_user_id?: string | null;
          category?: Database['public']['Enums']['support_ticket_category'];
          channel: Database['public']['Enums']['support_ticket_channel'];
          close_reason?: Database['public']['Enums']['support_ticket_close_reason'] | null;
          closed_at?: string | null;
          created_at?: string;
          first_replied_at?: string | null;
          follow_up_of_ticket_id?: string | null;
          id?: string;
          is_spam?: boolean;
          language?: string;
          last_message_at?: string;
          marked_spam_at?: string | null;
          merged_into_ticket_id?: string | null;
          number?: number;
          priority?: Database['public']['Enums']['support_ticket_priority'];
          requester_email?: string | null;
          requester_user_id?: string | null;
          solved_at?: string | null;
          status?: Database['public']['Enums']['support_ticket_status'];
          subject: string;
          tags?: string[];
          updated_at?: string;
        };
        Update: {
          assigned_to_user_id?: string | null;
          category?: Database['public']['Enums']['support_ticket_category'];
          channel?: Database['public']['Enums']['support_ticket_channel'];
          close_reason?: Database['public']['Enums']['support_ticket_close_reason'] | null;
          closed_at?: string | null;
          created_at?: string;
          first_replied_at?: string | null;
          follow_up_of_ticket_id?: string | null;
          id?: string;
          is_spam?: boolean;
          language?: string;
          last_message_at?: string;
          marked_spam_at?: string | null;
          merged_into_ticket_id?: string | null;
          number?: number;
          priority?: Database['public']['Enums']['support_ticket_priority'];
          requester_email?: string | null;
          requester_user_id?: string | null;
          solved_at?: string | null;
          status?: Database['public']['Enums']['support_ticket_status'];
          subject?: string;
          tags?: string[];
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'support_tickets_assigned_to_user_id_fkey';
            columns: ['assigned_to_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'support_tickets_follow_up_of_ticket_id_fkey';
            columns: ['follow_up_of_ticket_id'];
            isOneToOne: false;
            referencedRelation: 'support_tickets';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'support_tickets_merged_into_ticket_id_fkey';
            columns: ['merged_into_ticket_id'];
            isOneToOne: false;
            referencedRelation: 'support_tickets';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'support_tickets_requester_user_id_fkey';
            columns: ['requester_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      tag_names: {
        Row: {
          created_at: string;
          id: string;
          language_code: string;
          name: string;
          named_by_user_id: string | null;
          normalised_name: string;
          tag_id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          language_code: string;
          name: string;
          named_by_user_id?: string | null;
          normalised_name: string;
          tag_id: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          language_code?: string;
          name?: string;
          named_by_user_id?: string | null;
          normalised_name?: string;
          tag_id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'tag_names_language_code_fkey';
            columns: ['language_code'];
            isOneToOne: false;
            referencedRelation: 'languages';
            referencedColumns: ['code'];
          },
          {
            foreignKeyName: 'tag_names_named_by_user_id_fkey';
            columns: ['named_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'tag_names_tag_id_fkey';
            columns: ['tag_id'];
            isOneToOne: false;
            referencedRelation: 'tags';
            referencedColumns: ['id'];
          },
        ];
      };
      tags: {
        Row: {
          created_at: string;
          decided_at: string | null;
          decided_by_user_id: string | null;
          decision_reason: string | null;
          genre_slug: string | null;
          id: string;
          is_recommended: boolean;
          mood_slug: string | null;
          name: string;
          normalised_name: string;
          status: Database['public']['Enums']['tag_status'];
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          decided_at?: string | null;
          decided_by_user_id?: string | null;
          decision_reason?: string | null;
          genre_slug?: string | null;
          id?: string;
          is_recommended?: boolean;
          mood_slug?: string | null;
          name: string;
          normalised_name: string;
          status?: Database['public']['Enums']['tag_status'];
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          decided_at?: string | null;
          decided_by_user_id?: string | null;
          decision_reason?: string | null;
          genre_slug?: string | null;
          id?: string;
          is_recommended?: boolean;
          mood_slug?: string | null;
          name?: string;
          normalised_name?: string;
          status?: Database['public']['Enums']['tag_status'];
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'tags_decided_by_user_id_fkey';
            columns: ['decided_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'tags_genre_slug_fkey';
            columns: ['genre_slug'];
            isOneToOne: false;
            referencedRelation: 'genres';
            referencedColumns: ['slug'];
          },
          {
            foreignKeyName: 'tags_mood_slug_fkey';
            columns: ['mood_slug'];
            isOneToOne: false;
            referencedRelation: 'moods';
            referencedColumns: ['slug'];
          },
        ];
      };
      teacher_checks: {
        Row: {
          created_at: string;
          decided_at: string | null;
          decision_reason: string | null;
          id: string;
          link_expires_at: string | null;
          proof_path: string | null;
          school_domain: string | null;
          status: string;
          token_hash: string | null;
          updated_at: string;
          user_id: string;
          way: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          decided_at?: string | null;
          decision_reason?: string | null;
          id?: string;
          link_expires_at?: string | null;
          proof_path?: string | null;
          school_domain?: string | null;
          status: string;
          token_hash?: string | null;
          updated_at?: string;
          user_id: string;
          way: string;
        };
        Update: {
          created_at?: string;
          decided_at?: string | null;
          decision_reason?: string | null;
          id?: string;
          link_expires_at?: string | null;
          proof_path?: string | null;
          school_domain?: string | null;
          status?: string;
          token_hash?: string | null;
          updated_at?: string;
          user_id?: string;
          way?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'teacher_checks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      topic_follows: {
        Row: {
          category_id: string | null;
          created_at: string;
          id: string;
          tag_id: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          category_id?: string | null;
          created_at?: string;
          id?: string;
          tag_id?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          category_id?: string | null;
          created_at?: string;
          id?: string;
          tag_id?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'topic_follows_category_id_fkey';
            columns: ['category_id'];
            isOneToOne: false;
            referencedRelation: 'categories';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'topic_follows_tag_id_fkey';
            columns: ['tag_id'];
            isOneToOne: false;
            referencedRelation: 'tags';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'topic_follows_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      username_approvals: {
        Row: {
          approved_by_user_id: string;
          approved_name: string;
          approved_skeleton: string;
          created_at: string;
          id: string;
          name_kind: string;
          reason: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          approved_by_user_id: string;
          approved_name: string;
          approved_skeleton: string;
          created_at?: string;
          id?: string;
          name_kind: string;
          reason: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          approved_by_user_id?: string;
          approved_name?: string;
          approved_skeleton?: string;
          created_at?: string;
          id?: string;
          name_kind?: string;
          reason?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'username_approvals_approved_by_user_id_fkey';
            columns: ['approved_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'username_approvals_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      username_word_lists: {
        Row: {
          created_at: string;
          folded_word: string;
          id: string;
          language: string;
          match_rule: string;
          updated_at: string;
          word: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          folded_word?: string;
          id?: string;
          language: string;
          match_rule?: string;
          updated_at?: string;
          word: string;
        };
        Update: {
          created_at?: string;
          folded_word?: string;
          id?: string;
          language?: string;
          match_rule?: string;
          updated_at?: string;
          word?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'username_word_lists_language_fkey';
            columns: ['language'];
            isOneToOne: false;
            referencedRelation: 'languages';
            referencedColumns: ['code'];
          },
        ];
      };
      waitlist_entries: {
        Row: {
          admitted_at: string | null;
          admitted_by_code: boolean;
          created_at: string;
          id: string;
          interest: Database['public']['Enums']['waitlist_interest'];
          joined_at: string;
          staff_alert_attempts: number;
          staff_alert_claimed_at: string | null;
          staff_alert_sent_at: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          admitted_at?: string | null;
          admitted_by_code?: boolean;
          created_at?: string;
          id?: string;
          interest?: Database['public']['Enums']['waitlist_interest'];
          joined_at?: string;
          staff_alert_attempts?: number;
          staff_alert_claimed_at?: string | null;
          staff_alert_sent_at?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          admitted_at?: string | null;
          admitted_by_code?: boolean;
          created_at?: string;
          id?: string;
          interest?: Database['public']['Enums']['waitlist_interest'];
          joined_at?: string;
          staff_alert_attempts?: number;
          staff_alert_claimed_at?: string | null;
          staff_alert_sent_at?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'waitlist_entries_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      writer_follow_picks: {
        Row: {
          created_at: string;
          id: string;
          position: number;
          removed_at: string | null;
          updated_at: string;
          user_id: string;
          writer_user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          position: number;
          removed_at?: string | null;
          updated_at?: string;
          user_id: string;
          writer_user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          position?: number;
          removed_at?: string | null;
          updated_at?: string;
          user_id?: string;
          writer_user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'writer_follow_picks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'writer_follow_picks_writer_user_id_fkey';
            columns: ['writer_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      writer_ranks: {
        Row: {
          chapter_count: number;
          created_at: string;
          rank: Database['public']['Enums']['writer_rank'];
          updated_at: string;
          user_id: string;
          word_count: number;
        };
        ComputedFields: never;
        Insert: {
          chapter_count: number;
          created_at?: string;
          rank: Database['public']['Enums']['writer_rank'];
          updated_at?: string;
          user_id: string;
          word_count: number;
        };
        Update: {
          chapter_count?: number;
          created_at?: string;
          rank?: Database['public']['Enums']['writer_rank'];
          updated_at?: string;
          user_id?: string;
          word_count?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'writer_ranks_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      writer_spotlights: {
        Row: {
          agreed_at: string | null;
          created_at: string;
          declined_at: string | null;
          deleted_at: string | null;
          id: string;
          interview_url: string | null;
          reason_en: string;
          reason_ro: string;
          starts_on: string;
          updated_at: string;
          updated_by_user_id: string | null;
          user_id: string;
          writer_spotlight_answer: string | null;
        };
        ComputedFields: 'writer_spotlight_answer';
        Insert: {
          agreed_at?: string | null;
          created_at?: string;
          declined_at?: string | null;
          deleted_at?: string | null;
          id?: string;
          interview_url?: string | null;
          reason_en: string;
          reason_ro: string;
          starts_on: string;
          updated_at?: string;
          updated_by_user_id?: string | null;
          user_id: string;
        };
        Update: {
          agreed_at?: string | null;
          created_at?: string;
          declined_at?: string | null;
          deleted_at?: string | null;
          id?: string;
          interview_url?: string | null;
          reason_en?: string;
          reason_ro?: string;
          starts_on?: string;
          updated_at?: string;
          updated_by_user_id?: string | null;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'writer_spotlights_updated_by_user_id_fkey';
            columns: ['updated_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'writer_spotlights_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      writing_days: {
        Row: {
          created_at: string;
          day: string;
          id: string;
          updated_at: string;
          user_id: string;
          words: number;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          day: string;
          id?: string;
          updated_at?: string;
          user_id: string;
          words?: number;
        };
        Update: {
          created_at?: string;
          day?: string;
          id?: string;
          updated_at?: string;
          user_id?: string;
          words?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'writing_days_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      writing_habits: {
        Row: {
          created_at: string;
          days_per_week: number | null;
          id: string;
          month_goal: number;
          shows_streak: boolean;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          days_per_week?: number | null;
          id?: string;
          month_goal?: number;
          shows_streak?: boolean;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          days_per_week?: number | null;
          id?: string;
          month_goal?: number;
          shows_streak?: boolean;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'writing_habits_user_id_fkey';
            columns: ['user_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      writing_prompts: {
        Row: {
          campaign_slug: string | null;
          created_at: string;
          deleted_at: string | null;
          ends_on: string | null;
          id: string;
          is_first_view: boolean;
          is_listed: boolean;
          library_number: number | null;
          other_words: NonNullable<Json>;
          prompt_en: string;
          prompt_kind: string;
          prompt_ro: string | null;
          starts_on: string;
          tag_names: NonNullable<Json>;
          topic: string | null;
          updated_at: string;
          updated_by_user_id: string | null;
          writing_kind: string | null;
          is_open_library_prompt: boolean | null;
          library_prompt_address: string | null;
          writing_prompt_log_values: Json | null;
        };
        ComputedFields:
          'is_open_library_prompt' | 'library_prompt_address' | 'writing_prompt_log_values';
        Insert: {
          campaign_slug?: string | null;
          created_at?: string;
          deleted_at?: string | null;
          ends_on?: string | null;
          id?: string;
          is_first_view?: boolean;
          is_listed?: boolean;
          library_number?: number | null;
          other_words?: NonNullable<Json>;
          prompt_en: string;
          prompt_kind?: string;
          prompt_ro?: string | null;
          starts_on: string;
          tag_names?: NonNullable<Json>;
          topic?: string | null;
          updated_at?: string;
          updated_by_user_id?: string | null;
          writing_kind?: string | null;
        };
        Update: {
          campaign_slug?: string | null;
          created_at?: string;
          deleted_at?: string | null;
          ends_on?: string | null;
          id?: string;
          is_first_view?: boolean;
          is_listed?: boolean;
          library_number?: number | null;
          other_words?: NonNullable<Json>;
          prompt_en?: string;
          prompt_kind?: string;
          prompt_ro?: string | null;
          starts_on?: string;
          tag_names?: NonNullable<Json>;
          topic?: string | null;
          updated_at?: string;
          updated_by_user_id?: string | null;
          writing_kind?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'writing_prompts_campaign_slug_fkey';
            columns: ['campaign_slug'];
            isOneToOne: false;
            referencedRelation: 'landing_pages';
            referencedColumns: ['slug'];
          },
          {
            foreignKeyName: 'writing_prompts_updated_by_user_id_fkey';
            columns: ['updated_by_user_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
    };
    Views: {
      [_ in never]: never;
    };
    Functions: {
      about_cover_wall: { Args: Record<PropertyKey, never>; Returns: Json };
      about_page_classic_works: { Args: Record<PropertyKey, never>; Returns: number };
      about_page_countries: { Args: Record<PropertyKey, never>; Returns: Json };
      about_page_numbers: { Args: Record<PropertyKey, never>; Returns: Json };
      abuse_image_address_keep_time: { Args: Record<PropertyKey, never>; Returns: string };
      abuse_image_addresses_held: {
        Args: {
          evidence: Omit<
            Database['public']['Tables']['abuse_image_evidence']['Row'],
            Database['public']['Tables']['abuse_image_evidence']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      abuse_image_addresses_of: { Args: { target_evidence_id: string }; Returns: Json };
      abuse_image_case: {
        Args: { target_case_id: string };
        Returns: {
          ban_asked_at: string | null;
          ban_asked_by_user_id: string | null;
          claimed_at: string | null;
          claimed_by_user_id: string | null;
          created_at: string;
          deadline_at: string;
          decided_at: string | null;
          decided_by_user_id: string | null;
          decision: Database['public']['Enums']['moderation_action'] | null;
          disabled_at: string | null;
          id: string;
          is_safeguarding: boolean;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          preserve_until: string | null;
          received_at: string;
          reference: string;
          report_count: number;
          reporter_under_18: boolean;
          source: Database['public']['Enums']['case_source'];
          status: Database['public']['Enums']['case_status'];
          tier: Database['public']['Enums']['case_tier'];
          top_reason: Database['public']['Enums']['report_reason'] | null;
          translated_at: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'cases';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      abuse_image_file_may_go: { Args: { bucket: string; path: string }; Returns: boolean };
      abuse_image_is_cleared: {
        Args: {
          picture: Omit<
            Database['public']['Tables']['picture_checks']['Row'],
            Database['public']['Tables']['picture_checks']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      abuse_image_reversal_text: {
        Args: {
          reversal: Omit<
            Database['public']['Tables']['abuse_image_reversals']['Row'],
            Database['public']['Tables']['abuse_image_reversals']['ComputedFields']
          >;
        };
        Returns: string;
      };
      accept_current_legal_versions: {
        Args: { document_slugs: string[]; reading_language?: string };
        Returns: number;
      };
      account_deletion_must_wait: { Args: { target_user_id: string }; Returns: boolean };
      account_deletion_rules: {
        Args: Record<PropertyKey, never>;
        Returns: {
          action: string;
          step: number;
          table_name: string;
          why: string;
        }[];
      };
      account_for_email: { Args: { address: string }; Returns: string };
      account_has_email: { Args: { target_user_id: string }; Returns: boolean };
      account_is_new: { Args: { target_user_id: string }; Returns: boolean };
      account_last_used_on: { Args: { target_user_id: string }; Returns: string };
      account_may_get_phone_notifications: { Args: { target_user_id: string }; Returns: boolean };
      account_set_up_before_now: { Args: { target_user_id: string }; Returns: boolean };
      account_signed_in_recently: { Args: Record<PropertyKey, never>; Returns: boolean };
      account_state: {
        Args: { target_user_id: string };
        Returns: Database['public']['Enums']['account_status'];
      };
      act_of_story: { Args: { act_id: string; target_story_id: string }; Returns: string };
      active_sanction: {
        Args: { target_user_id: string; wanted_kind: Database['public']['Enums']['sanction_kind'] };
        Returns: {
          age_reason: string | null;
          applied_by_user_id: string;
          case_id: string | null;
          created_at: string;
          ends_at: string | null;
          id: string;
          kind: Database['public']['Enums']['sanction_kind'];
          lift_reason: string | null;
          lifted_at: string | null;
          lifted_by_user_id: string | null;
          note: string;
          starts_at: string;
          updated_at: string;
          user_id: string;
          was_under_18: boolean | null;
        };
        SetofOptions: {
          from: '*';
          to: 'sanctions';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      ad_booking_clash: {
        Args: {
          first_day: string;
          last_day: string;
          leave_out_id: string;
          wanted_slot_key: string;
        };
        Returns: string;
      };
      ad_booking_targets: {
        Args: { fields: Json };
        Returns: {
          categories: string[];
          languages: string[];
          tags: string[];
        }[];
      };
      ad_network_is_ready: { Args: Record<PropertyKey, never>; Returns: boolean };
      ad_placement_week: {
        Args: {
          network_ready: boolean;
          slot_format: Database['public']['Enums']['ad_format'];
          wanted_slot_key: string;
          week_start: string;
        };
        Returns: Json;
      };
      ad_slot_is_booked: { Args: { wanted_slot_key: string }; Returns: boolean };
      add_bible_section: { Args: { section_name: string; story_slug: string }; Returns: Json };
      add_chapter_scene: { Args: { chapter_code: string; scene_title: string }; Returns: Json };
      add_chapter_share: { Args: { target_chapter_id: string }; Returns: undefined };
      add_chapter_to_act: { Args: { act_id: string; story_slug: string }; Returns: Json };
      add_character_detail: {
        Args: { field_name: string; own_group: string; sheet_group: string; story_slug: string };
        Returns: Json;
      };
      add_character_field: { Args: { field_name: string; story_slug: string }; Returns: Json };
      add_character_relationship: {
        Args: {
          cousin_degree?: number;
          cousin_removed?: number;
          custom_label: string;
          from_character_id: string;
          note: string;
          relationship_kind: string;
          reverse_label?: string;
          to_character_id: string;
        };
        Returns: Json;
      };
      add_copied_work_note: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      add_email_to_support_ticket: {
        Args: {
          body: string;
          email_message_id: string;
          ticket: Omit<
            Database['public']['Tables']['support_tickets']['Row'],
            Database['public']['Tables']['support_tickets']['ComputedFields']
          >;
        };
        Returns: number;
      };
      add_first_reader: { Args: { chapter_code: string; wanted_handle: string }; Returns: Json };
      add_first_reader_rows: {
        Args: {
          chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
          handles: string[];
        };
        Returns: undefined;
      };
      add_marketing_detail: { Args: { detail_name: string; story_slug: string }; Returns: Json };
      add_missing_website_link_cards: { Args: { group_size: number }; Returns: number };
      add_plan_act: { Args: { act_name: string; story_slug: string }; Returns: Json };
      add_reading_minute: { Args: Record<PropertyKey, never>; Returns: number };
      add_series_story: {
        Args: { series_slug: string; target_story_id: string };
        Returns: undefined;
      };
      add_story_event: {
        Args: {
          description: string;
          display_date: string;
          event_title: string;
          sort_value: number;
          story_slug: string;
        };
        Returns: Json;
      };
      add_story_idea: {
        Args: { idea_body: string; idea_kind: string; story_slug: string };
        Returns: Json;
      };
      add_story_language: {
        Args: { blurb: string; language_code: string; story_slug: string; title: string };
        Returns: Json;
      };
      add_to_activity_totals: {
        Args: { app_minutes: number; for_day: string; new_member: number; reading_minutes: number };
        Returns: undefined;
      };
      admin_abuse_image_evidence: { Args: { target_case_id: string }; Returns: Json };
      admin_abuse_image_reversal: { Args: { target_case_id: string }; Returns: Json };
      admin_account_notes: {
        Args: { page_number?: number; page_size?: number; target_user_id: string };
        Returns: {
          author_handle: string;
          author_user_id_short: string;
          body: string;
          created_at: string;
          id: string;
          total_count: number;
        }[];
      };
      admin_account_open_cases: {
        Args: { target_user_id: string };
        Returns: {
          case_id: string;
          deadline_at: string;
          item_type: Database['public']['Enums']['reportable_type'];
          reference: string;
          tier: Database['public']['Enums']['case_tier'];
          top_reason: Database['public']['Enums']['report_reason'];
        }[];
      };
      admin_account_sanctions: {
        Args: { target_user_id: string };
        Returns: {
          age_reason: string;
          applied_by_handle: string;
          case_reference: string;
          ends_at: string;
          id: string;
          is_live: boolean;
          kind: Database['public']['Enums']['sanction_kind'];
          lifted_at: string;
          note: string;
          starts_at: string;
          was_under_18: boolean;
        }[];
      };
      admin_acknowledge_on_call_alert: { Args: { alert_id: string }; Returns: boolean };
      admin_ad_placements: { Args: { week_count?: number }; Returns: Json };
      admin_add_account_note: { Args: { body: string; target_user_id: string }; Returns: string };
      admin_add_ad_blocked_category: {
        Args: { label_en: string; label_ro: string; new_key: string };
        Returns: undefined;
      };
      admin_add_classic_author: { Args: { author_name: string; died: number }; Returns: string };
      admin_add_name_word: {
        Args: { how_it_matches: string; new_word: string; word_language: string };
        Returns: string;
      };
      admin_add_nudge_word: {
        Args: { new_phrase: string; word_language: string };
        Returns: string;
      };
      admin_add_reserved_name: {
        Args: { how_it_matches: string; new_name: string };
        Returns: string;
      };
      admin_admit_from_waitlist: { Args: { entry_ids: string[] }; Returns: number };
      admin_admit_waitlist_wave: {
        Args: { how_many: number; wanted_country: string; wanted_interest: string };
        Returns: number;
      };
      admin_age_closing: { Args: { target_user_id: string }; Returns: Json };
      admin_age_decisions_waiting: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_appeals_queue: {
        Args: { status_filter?: Database['public']['Enums']['appeal_status'] };
        Returns: {
          answer_by: string;
          appellant_handle: string;
          case_reference: string;
          created_at: string;
          decided_at: string;
          decided_by_handle: string;
          decided_by_original_decider: boolean;
          decision_note: string;
          explanation: string;
          id: string;
          item_summary: string;
          may_decide: boolean;
          may_mark_reviewed: boolean;
          message_to_person: string;
          needs_owner_review: boolean;
          original_decider_handle: string;
          received_on: string;
          recorded_by_handle: string;
          reference: string;
          statement_action: Database['public']['Enums']['statement_action'];
          statement_reference: string;
          status: Database['public']['Enums']['appeal_status'];
        }[];
      };
      admin_apply_sanction: {
        Args: {
          days?: number;
          message_to_person?: string;
          note_text?: string;
          source_case_id?: string;
          target_user_id: string;
          wanted_kind: Database['public']['Enums']['sanction_kind'];
        };
        Returns: string;
      };
      admin_apply_story_settings: {
        Args: {
          changes: Json;
          story_row: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      admin_approve_picture: {
        Args: {
          new_rating?: Database['public']['Enums']['story_rating'];
          note_text: string;
          target_case_id: string;
        };
        Returns: boolean;
      };
      admin_approve_username: {
        Args: {
          approved_name: string;
          name_kind: string;
          reason_given: string;
          target_user_id: string;
        };
        Returns: string;
      };
      admin_archive_house_ad: { Args: { target_house_ad_id: string }; Returns: undefined };
      admin_archive_landing_page: { Args: { target_page_id: string }; Returns: undefined };
      admin_ask_birth_date_proof: {
        Args: { reason_given: string; target_user_id: string };
        Returns: boolean;
      };
      admin_ask_data_request_confirmation: { Args: { target_request_id: string }; Returns: Json };
      admin_ask_data_request_parent: {
        Args: { signature: string; target_request_id: string; token_hash: string };
        Returns: Json;
      };
      admin_assign_mail: {
        Args: { assignee_handle: string; thread_reference: string };
        Returns: boolean;
      };
      admin_ban_appeal: { Args: { target_user_id: string }; Returns: Json };
      admin_banned_content_count: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_banned_copies_waiting: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_banned_copy: { Args: { target_user_id: string }; Returns: Json };
      admin_banned_deletion: { Args: { target_request_id: string }; Returns: Json };
      admin_banned_deletion_target: {
        Args: { must_be_open: boolean; note_text: string; target_request_id: string };
        Returns: {
          channel: Database['public']['Enums']['data_request_channel'];
          closed_at: string | null;
          copies_sent: NonNullable<Json>;
          created_at: string;
          created_by_user_id: string;
          due_on: string;
          extended_at: string | null;
          extended_to: string | null;
          extension_reason: string | null;
          goes_to_parent: boolean;
          handled_by_user_id: string;
          id: string;
          identity: Database['public']['Enums']['data_request_identity'];
          identity_answered_at: string | null;
          identity_asked_at: string | null;
          note: string;
          outcome: string | null;
          parent_check_token_hash: string | null;
          parent_copy_opened_at: string | null;
          parent_copy_sent_at: string | null;
          parent_copy_token_hash: string | null;
          received_on: string;
          reference: string;
          request_type: Database['public']['Enums']['data_request_type'];
          state: Database['public']['Enums']['data_request_state'];
          support_ticket_id: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'data_requests';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      admin_book_ad_slot: { Args: { fields: Json; target_campaign_id: string }; Returns: string };
      admin_brand_assets: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_build_evidence_pack: {
        Args: { reason_given: string; target_case_id: string };
        Returns: Json;
      };
      admin_call_failures: {
        Args: { since?: string };
        Returns: {
          accounts: number;
          call_kind: string;
          call_name: string;
          error_code: string;
          failures: number;
          first_seen: string;
          last_seen: string;
          status_code: number;
        }[];
      };
      admin_cancel_ad_booking: {
        Args: { reason: string; target_booking_id: string };
        Returns: undefined;
      };
      admin_case_account_links: { Args: { target_case_id: string }; Returns: Json };
      admin_case_actions: {
        Args: { target_case_id: string };
        Returns: {
          action: Database['public']['Enums']['moderation_action'];
          created_at: string;
          note: string;
          sent_message: boolean;
          staff_handle: string;
        }[];
      };
      admin_case_embed: { Args: { target_case_id: string }; Returns: Json };
      admin_case_kept_text: { Args: { target_case_id: string }; Returns: Json };
      admin_case_message: { Args: { target_case_id: string }; Returns: Json };
      admin_case_notices: {
        Args: { target_case_id: string };
        Returns: {
          alerted_at: string;
          authority_name: string;
          content_url: string;
          copy_source_author: string;
          copy_source_passage: string;
          copy_source_reference: string;
          copy_source_title: string;
          explanation: string;
          kind: string;
          language: string;
          notice_id: string;
          notifier_email: string;
          notifier_name: string;
          order_reference: string;
          reason: Database['public']['Enums']['report_reason'];
          received_at: string;
          reference: string;
        }[];
      };
      admin_case_picture: { Args: { target_case_id: string }; Returns: Json };
      admin_case_referrals: { Args: { target_case_id: string }; Returns: Json };
      admin_case_reports: {
        Args: { target_case_id: string };
        Returns: {
          copy_source_author: string;
          copy_source_passage: string;
          copy_source_reference: string;
          copy_source_title: string;
          created_at: string;
          detail_answer: string;
          detail_asked_at: string;
          detail_question: string;
          details: string;
          reason: Database['public']['Enums']['report_reason'];
          reference: string;
          reported_passage: string;
          reporter_age_band: Database['public']['Enums']['age_band'];
          reporter_handle: string;
        }[];
      };
      admin_case_shared_draft: { Args: { target_case_id: string }; Returns: Json };
      admin_case_statements: { Args: { target_case_id: string }; Returns: Json };
      admin_case_support_contacts: { Args: { target_case_id: string }; Returns: Json };
      admin_case_texts_to_translate: { Args: { target_case_id: string }; Returns: Json };
      admin_case_translation: { Args: { target_case_id: string }; Returns: Json };
      admin_certificate: { Args: { code: string }; Returns: Json };
      admin_change_ad_booking: {
        Args: { fields: Json; target_booking_id: string };
        Returns: undefined;
      };
      admin_change_banned_deletion: {
        Args: { note_text: string; target_request_id: string; wanted_change: string };
        Returns: Json;
      };
      admin_change_story_settings: {
        Args: { changes: Json; reason_code: string; reason_text: string; target_story_id: string };
        Returns: Json;
      };
      admin_chapter_text: { Args: { target_chapter_id: string }; Returns: Json };
      admin_check_birth_date_of_proof: {
        Args: {
          corrected_birth_date?: string;
          decision: string;
          reason: string;
          request_id: string;
        };
        Returns: boolean;
      };
      admin_check_report_texts: {
        Args: { is_checked: boolean; language_code: string };
        Returns: boolean;
      };
      admin_claim_case: { Args: { target_case_id: string }; Returns: boolean };
      admin_class_gifts: {
        Args: { first_handle?: string; second_handle?: string; target_chapter_id?: string };
        Returns: Json;
      };
      admin_class_point_flags: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_class_spaces: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_classic_author_details: { Args: { target_author_id: string }; Returns: Json };
      admin_classic_chapter: { Args: { target_chapter_code: string }; Returns: Json };
      admin_classic_suggestions: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_clear_brand_asset: {
        Args: { target_slot: Database['public']['Enums']['brand_asset_slot'] };
        Returns: undefined;
      };
      admin_clear_list_page_background: {
        Args: { list_key: string; list_kind: string; market: string };
        Returns: undefined;
      };
      admin_close_account_for_abuse_image: {
        Args: { account_message: string; note_text: string; target_case_id: string };
        Returns: boolean;
      };
      admin_close_account_for_age: {
        Args: {
          chosen_reason: string;
          message_to_person: string;
          note_text: string;
          target_user_id: string;
        };
        Returns: string;
      };
      admin_close_class_point_flag: { Args: { flag_id: string }; Returns: undefined };
      admin_close_data_request: {
        Args: { outcome: string; target_request_id: string };
        Returns: Json;
      };
      admin_close_unmatched_notice: {
        Args: { note: string; target_notice_id: string };
        Returns: undefined;
      };
      admin_complete_compliance_entry: {
        Args: { action: string; done_at?: string; entry_reference: string };
        Returns: string;
      };
      admin_compliance_log: { Args: { for_export?: boolean }; Returns: Json };
      admin_confirm_abuse_image_reversal: { Args: { target_case_id: string }; Returns: boolean };
      admin_confirm_safety_contact: { Args: { target_contact_id: string }; Returns: boolean };
      admin_contest_entries: { Args: { target_contest_id: string }; Returns: Json };
      admin_contest_problems: { Args: { target_contest_id: string }; Returns: string[] };
      admin_convert_ticket_to_report: {
        Args: {
          content_address: string;
          explanation: string;
          reason: Database['public']['Enums']['report_reason'];
          ticket_number: number;
        };
        Returns: Json;
      };
      admin_copy_landing_page: {
        Args: { new_slug: string; source_page_id: string };
        Returns: string;
      };
      admin_create_class_space: {
        Args: { description: string; name: string; school_name: string; teacher_handle: string };
        Returns: Json;
      };
      admin_create_contest: { Args: { landing_slug: string }; Returns: string };
      admin_create_invite: {
        Args: { admits?: number; private_note?: string; valid_days?: number };
        Returns: {
          code: string;
          expires_at: string;
          invite_id: string;
        }[];
      };
      admin_create_landing_page: {
        Args: {
          layout_name?: string;
          new_page_type: string;
          new_slug: string;
          starting_content?: Json;
        };
        Returns: string;
      };
      admin_custom_roles: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_data_request: { Args: { target_request_id: string }; Returns: Json };
      admin_data_request_copy_target: {
        Args: { target_request_id: string };
        Returns: {
          channel: Database['public']['Enums']['data_request_channel'];
          closed_at: string | null;
          copies_sent: NonNullable<Json>;
          created_at: string;
          created_by_user_id: string;
          due_on: string;
          extended_at: string | null;
          extended_to: string | null;
          extension_reason: string | null;
          goes_to_parent: boolean;
          handled_by_user_id: string;
          id: string;
          identity: Database['public']['Enums']['data_request_identity'];
          identity_answered_at: string | null;
          identity_asked_at: string | null;
          note: string;
          outcome: string | null;
          parent_check_token_hash: string | null;
          parent_copy_opened_at: string | null;
          parent_copy_sent_at: string | null;
          parent_copy_token_hash: string | null;
          received_on: string;
          reference: string;
          request_type: Database['public']['Enums']['data_request_type'];
          state: Database['public']['Enums']['data_request_state'];
          support_ticket_id: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'data_requests';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      admin_data_request_export: { Args: { target_request_id: string }; Returns: Json };
      admin_data_request_left_out: { Args: { target_request_id: string }; Returns: string };
      admin_data_request_target: {
        Args: { must_be_open: boolean; target_request_id: string };
        Returns: {
          channel: Database['public']['Enums']['data_request_channel'];
          closed_at: string | null;
          copies_sent: NonNullable<Json>;
          created_at: string;
          created_by_user_id: string;
          due_on: string;
          extended_at: string | null;
          extended_to: string | null;
          extension_reason: string | null;
          goes_to_parent: boolean;
          handled_by_user_id: string;
          id: string;
          identity: Database['public']['Enums']['data_request_identity'];
          identity_answered_at: string | null;
          identity_asked_at: string | null;
          note: string;
          outcome: string | null;
          parent_check_token_hash: string | null;
          parent_copy_opened_at: string | null;
          parent_copy_sent_at: string | null;
          parent_copy_token_hash: string | null;
          received_on: string;
          reference: string;
          request_type: Database['public']['Enums']['data_request_type'];
          state: Database['public']['Enums']['data_request_state'];
          support_ticket_id: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'data_requests';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      admin_data_requests: { Args: { only_open: boolean }; Returns: Json };
      admin_decide_appeal: {
        Args: {
          message_to_person: string;
          note_text: string;
          outcome: Database['public']['Enums']['appeal_status'];
          target_appeal_id: string;
        };
        Returns: boolean;
      };
      admin_decide_case: {
        Args: {
          chosen_action: Database['public']['Enums']['moderation_action'];
          kept_text_id?: string;
          kept_text_quote?: string;
          message_to_person?: string;
          note_text: string;
          suspension_days?: number;
          target_case_id: string;
        };
        Returns: boolean;
      };
      admin_decide_manual_age_check: {
        Args: {
          corrected_birth_date?: string;
          decision: string;
          reason: string;
          request_id: string;
        };
        Returns: Json;
      };
      admin_decide_teacher_check: {
        Args: { check_id: string; decision: string; reason: string };
        Returns: Json;
      };
      admin_delete_canned_reply: { Args: { reply_id: string }; Returns: boolean };
      admin_delete_forum: { Args: { forum_id: string; reason: string }; Returns: undefined };
      admin_delete_home_comment_pick: { Args: { pick_id: string }; Returns: boolean };
      admin_delete_live_session: { Args: { session_id: string }; Returns: boolean };
      admin_delete_submission_call: { Args: { call_id: string }; Returns: boolean };
      admin_delete_writer_spotlight: { Args: { spotlight_id: string }; Returns: boolean };
      admin_delete_writing_prompt: { Args: { prompt_id: string }; Returns: boolean };
      admin_describe_abuse_image: {
        Args: { description_text: string; evidence_id: string };
        Returns: boolean;
      };
      admin_disqualify_contest_entry: {
        Args: { reason: string; target_entry_id: string };
        Returns: string;
      };
      admin_due_decision_emails: {
        Args: Record<PropertyKey, never>;
        Returns: {
          decided_at: string;
          kind: string;
          language: string;
          notice_id: string;
          notifier_email: string;
          outcome: string;
          reference: string;
        }[];
      };
      admin_emergency_disable: {
        Args: {
          message_to_person: string;
          note_text: string;
          target_case_id: string;
          tell_uploader: boolean;
        };
        Returns: string;
      };
      admin_end_sponsor_campaign: {
        Args: { reason: string; target_campaign_id: string };
        Returns: undefined;
      };
      admin_end_story_visibility_state: {
        Args: {
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          leaving_state: string;
          reason_text: string;
        };
        Returns: undefined;
      };
      admin_export_audit_log: {
        Args: {
          action_prefix?: string;
          from_date?: string;
          staff_handle?: string;
          target_user_id?: string;
          to_date?: string;
        };
        Returns: Database['public']['CompositeTypes']['audit_log_row'][];
        SetofOptions: {
          from: '*';
          to: 'audit_log_row';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      admin_extend_data_request: {
        Args: { extra_months: number; reason: string; target_request_id: string };
        Returns: Json;
      };
      admin_featured_candidates: {
        Args: {
          category_slug?: string;
          page_offset?: number;
          page_size?: number;
          rating?: Database['public']['Enums']['story_rating'];
          view?: string;
        };
        Returns: Json;
      };
      admin_find_accounts: {
        Args: { search_text: string };
        Returns: {
          email_masked: string;
          handle: string;
          matched_by: string;
          pen_name: string;
          staff_roles: Database['public']['Enums']['staff_role'][];
          user_id: string;
        }[];
      };
      admin_finish_data_request_copy: { Args: { target_request_id: string }; Returns: Json };
      admin_first_pieces_waiting: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_fix_classic_typo: {
        Args: { corrected_body: string; reason_given: string; target_chapter_code: string };
        Returns: Json;
      };
      admin_grant_role: {
        Args: {
          granted_role: Database['public']['Enums']['staff_role'];
          reason_given: string;
          target_user_id: string;
        };
        Returns: boolean;
      };
      admin_growth_numbers: { Args: { range_days?: number }; Returns: Json };
      admin_help_places: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_hide_abuse_image: { Args: { target_case_id: string }; Returns: Json };
      admin_hold_abuse_image_notice: {
        Args: {
          police_name: string;
          police_reference: string;
          target_case_id: string;
          wait_until: string;
        };
        Returns: boolean;
      };
      admin_home_comment_candidates: {
        Args: Record<PropertyKey, never>;
        Returns: {
          body: string;
          chapter_position: number;
          comment_id: string;
          display_name: string;
          handle: string;
          story_title: string;
          written_at: string;
        }[];
      };
      admin_home_comment_picks: {
        Args: Record<PropertyKey, never>;
        Returns: {
          answer: string;
          body: string;
          can_show: boolean;
          chapter_position: number;
          display_name: string;
          handle: string;
          is_on_home_page: boolean;
          pick_id: string;
          story_title: string;
        }[];
      };
      admin_house_ads: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_import_classics: { Args: { list_rows: Json }; Returns: Json };
      admin_investor_numbers: { Args: { months?: number }; Returns: Json };
      admin_invite_home_comment: { Args: { target_comment: string }; Returns: string };
      admin_invite_writer_spotlight: {
        Args: { first_day: string; reason_en: string; reason_ro: string; target_handle: string };
        Returns: string;
      };
      admin_issue_contest_certificates: { Args: { target_contest_id: string }; Returns: Json };
      admin_join_prompt_promotions: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_keep_ban: {
        Args: { reason_given: string; target_sanction_id: string };
        Returns: undefined;
      };
      admin_landing_picture_states: { Args: { target_page_id: string }; Returns: Json };
      admin_lift_sanction: {
        Args: { reason_given: string; target_sanction_id: string };
        Returns: boolean;
      };
      admin_link_returning_user: {
        Args: { other_handle: string; reason_given: string; target_case_id: string };
        Returns: string;
      };
      admin_link_tag: {
        Args: { genre_slug: string; mood_slug: string; tag_id: string };
        Returns: undefined;
      };
      admin_list_accounts: {
        Args: {
          age_band_filter?: Database['public']['Enums']['age_band'];
          country_filter?: string;
          joined_since?: string;
          page_number?: number;
          page_size?: number;
          seen_since?: string;
          sort_order?: string;
          status_filter?: Database['public']['Enums']['account_status'];
        };
        Returns: {
          account_status: Database['public']['Enums']['account_status'];
          age_band: Database['public']['Enums']['age_band'];
          country_code: string;
          email_masked: string;
          handle: string;
          joined_at: string;
          last_used_on: string;
          open_case_count: number;
          pen_name: string;
          sanction_kinds: Database['public']['Enums']['sanction_kind'][];
          total_count: number;
          user_id: string;
        }[];
      };
      admin_list_calls: {
        Args: {
          before?: string;
          kind?: string;
          max_rows?: number;
          name_contains?: string;
          only_failures?: boolean;
          person_handle?: string;
          since?: string;
        };
        Returns: {
          app_version: string;
          call_kind: string;
          call_name: string;
          called_at: string;
          duration_ms: number;
          error_code: string;
          handle: string;
          http_method: string;
          id: string;
          outcome: string;
          route_path: string;
          status_code: number;
          user_id: string;
        }[];
      };
      admin_list_classic_authors: {
        Args: Record<PropertyKey, never>;
        Returns: {
          died_year: number;
          id: string;
          name: string;
        }[];
      };
      admin_list_classics: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_list_client_errors: {
        Args: { max_rows?: number; since?: string };
        Returns: {
          app_version: string;
          browser_family: string;
          created_at: string;
          error_message: string;
          error_name: string;
          id: string;
          route_path: string;
        }[];
      };
      admin_list_forums: {
        Args: Record<PropertyKey, never>;
        Returns: {
          accent: Database['public']['Enums']['forum_accent'];
          icon: string;
          id: string;
          is_pinned: boolean;
          level: number;
          missing_languages: string[];
          names: Json;
          parent_id: string;
          position: number;
          slug: string;
        }[];
      };
      admin_list_invites: {
        Args: Record<PropertyKey, never>;
        Returns: {
          created_at: string;
          expires_at: string;
          id: string;
          link_code: string;
          made_by_handle: string;
          max_uses: number;
          note: string;
          revoked_at: string;
          status: string;
          use_count: number;
        }[];
      };
      admin_list_page_backgrounds: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_list_page_lines: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_list_staff: {
        Args: Record<PropertyKey, never>;
        Returns: {
          handle: string;
          is_intern: boolean;
          permissions: Database['public']['Enums']['staff_permission'][];
          roles: Database['public']['Enums']['staff_role'][];
          user_id: string;
        }[];
      };
      admin_list_tags: {
        Args: { which_tags: string };
        Returns: {
          created_at: string;
          genre_slug: string;
          is_recommended: boolean;
          missing_languages: string[];
          mood_slug: string;
          name: string;
          names: Json;
          status: Database['public']['Enums']['tag_status'];
          story_count: number;
          suggested_genre_slug: string;
          suggested_mood_slug: string;
          tag_id: string;
        }[];
      };
      admin_lock_forum_thread: {
        Args: { reason: string; thread_number: number };
        Returns: undefined;
      };
      admin_log_abuse_file_deleted: { Args: { target_evidence_id: string }; Returns: boolean };
      admin_log_compliance_entry: {
        Args: {
          action?: string;
          authority: string;
          done_at?: string;
          kind: Database['public']['Enums']['compliance_entry_kind'];
          received: string;
          what_was_asked: string;
        };
        Returns: string;
      };
      admin_log_referral: {
        Args: {
          authority_name: string;
          authority_reference?: string;
          is_police_report?: boolean;
          note_text?: string;
          target_case_id: string;
        };
        Returns: string;
      };
      admin_log_reversal_told_police: {
        Args: { target_case_id: string; told_on: string };
        Returns: boolean;
      };
      admin_manual_age_check: { Args: { request_id: string }; Returns: Json };
      admin_manual_age_checks: {
        Args: Record<PropertyKey, never>;
        Returns: {
          age_band: Database['public']['Enums']['age_band'];
          age_check_result: Database['public']['Enums']['age_check_result'];
          answer_by: string;
          attempts: Json;
          birth_month: number;
          birth_year: number;
          handle: string;
          has_proof: boolean;
          is_for_birth_date: boolean;
          proof_expired: boolean;
          request_id: string;
          requested_at: string;
        }[];
      };
      admin_march_numbers: { Args: { days?: number }; Returns: Json };
      admin_mark_appeal_reviewed: { Args: { target_appeal_id: string }; Returns: boolean };
      admin_mark_case_read_in_firefox: { Args: { target_case_id: string }; Returns: string };
      admin_mark_case_translated: { Args: { target_case_id: string }; Returns: string };
      admin_mark_contest_prize_sent: {
        Args: { parent_consent_on_file: boolean; target_entry_id: string };
        Returns: undefined;
      };
      admin_mark_decision_emails_sent: { Args: { notice_ids: string[] }; Returns: number };
      admin_mark_safeguarding: {
        Args: { reason_given: string; target_case_id: string };
        Returns: boolean;
      };
      admin_mark_support_spam: { Args: { spam: boolean; ticket_number: number }; Returns: boolean };
      admin_member_details: {
        Args: { target_user_id: string };
        Returns: {
          bio: string;
          country_code: string;
          handle: string;
          has_own_avatar: boolean;
          legal_region_code: string;
          locale: string;
          pen_name: string;
        }[];
      };
      admin_merge_support_tickets: {
        Args: { source_number: number; target_number: number };
        Returns: number;
      };
      admin_metrics_overview: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_moderation_queue: {
        Args: {
          case_id?: string;
          claimed_filter?: string;
          reason_filter?: Database['public']['Enums']['report_reason'];
          search_text?: string;
          source_filter?: Database['public']['Enums']['case_source'];
          status_filter?: Database['public']['Enums']['case_status'];
          tier_filter?: Database['public']['Enums']['case_tier'];
          under_18_filter?: boolean;
        };
        Returns: Database['public']['CompositeTypes']['moderation_queue_row'][];
        SetofOptions: {
          from: '*';
          to: 'moderation_queue_row';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      admin_moderator_mail_inbox: {
        Args: { assigned_filter?: string; status_filter?: string };
        Returns: {
          assigned_handle: string;
          assigned_to_me: boolean;
          last_message_at: string;
          member_handle: string;
          message_count: number;
          reference: string;
          status: string;
          subject: string;
        }[];
      };
      admin_moderator_mail_thread: { Args: { thread_reference: string }; Returns: Json };
      admin_move_category: { Args: { category_slug: string; move_by: number }; Returns: number };
      admin_name_tag: { Args: { names: Json; tag_id: string }; Returns: undefined };
      admin_names_like_staff: {
        Args: Record<PropertyKey, never>;
        Returns: {
          name: string;
          name_kind: string;
          user_id: string;
        }[];
      };
      admin_names_to_write: {
        Args: { wanted_language: string };
        Returns: {
          english: string;
          is_waiting: boolean;
          key: string;
          kind: string;
          romanian: string;
        }[];
      };
      admin_on_call_alerts: {
        Args: Record<PropertyKey, never>;
        Returns: {
          acknowledged_at: string;
          alert_id: string;
          case_id: string;
          case_reference: string;
          created_at: string;
          escalated_at: string;
          kind: string;
          notice_reference: string;
          on_call_handle: string;
        }[];
      };
      admin_on_call_rota: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_open_abuse_image_reversals: {
        Args: Record<PropertyKey, never>;
        Returns: {
          case_id: string;
          case_reference: string;
          task: string;
        }[];
      };
      admin_open_age_proof: { Args: { file_id: string }; Returns: string };
      admin_open_contest: { Args: { target_contest_id: string }; Returns: undefined };
      admin_open_data_request: {
        Args: {
          channel: Database['public']['Enums']['data_request_channel'];
          note: string;
          received_on: string;
          request_type: Database['public']['Enums']['data_request_type'];
          target_user_id: string;
        };
        Returns: Json;
      };
      admin_open_data_request_copy: {
        Args: { files: Json; target_request_id: string };
        Returns: Json;
      };
      admin_open_data_request_file: {
        Args: { target_export_id: string; target_request_id: string };
        Returns: string;
      };
      admin_open_teacher_proof: { Args: { check_id: string }; Returns: string };
      admin_open_ticket_data_request: {
        Args: {
          request_type: Database['public']['Enums']['data_request_type'];
          ticket_number: number;
        };
        Returns: Json;
      };
      admin_order_timeline: { Args: { target_case_id: string }; Returns: Json };
      admin_page_search_overrides: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_passage_case: {
        Args: { case_reference: string };
        Returns: {
          ban_asked_at: string | null;
          ban_asked_by_user_id: string | null;
          claimed_at: string | null;
          claimed_by_user_id: string | null;
          created_at: string;
          deadline_at: string;
          decided_at: string | null;
          decided_by_user_id: string | null;
          decision: Database['public']['Enums']['moderation_action'] | null;
          disabled_at: string | null;
          id: string;
          is_safeguarding: boolean;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          preserve_until: string | null;
          received_at: string;
          reference: string;
          report_count: number;
          reporter_under_18: boolean;
          source: Database['public']['Enums']['case_source'];
          status: Database['public']['Enums']['case_status'];
          tier: Database['public']['Enums']['case_tier'];
          top_reason: Database['public']['Enums']['report_reason'] | null;
          translated_at: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'cases';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      admin_passage_place: {
        Args: { full_text: string; occurrence: number; passage: string };
        Returns: number;
      };
      admin_pause_reporting: {
        Args: { note_text?: string; reporter_handle: string; source_case_id?: string };
        Returns: string;
      };
      admin_picture_reject_reasons: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_pictures_to_check: { Args: Record<PropertyKey, never>; Returns: Json[] };
      admin_plan_banned_deletion: {
        Args: { note_text: string; target_request_id: string };
        Returns: Json;
      };
      admin_posting_numbers: { Args: { weeks?: number }; Returns: Json };
      admin_prompt_picks_state: { Args: { prompt_id: string }; Returns: Json };
      admin_publish_classic: { Args: { target_story_id: string }; Returns: Json };
      admin_publish_cms_version: { Args: { version_id: string }; Returns: string };
      admin_publish_contest_results: { Args: { target_contest_id: string }; Returns: undefined };
      admin_publish_guide: { Args: { version_id: string }; Returns: string };
      admin_publish_interface_text: { Args: { version_id: string }; Returns: string };
      admin_publish_landing_page: { Args: { version_id: string }; Returns: string };
      admin_put_back_passage: {
        Args: {
          reason_code: string;
          reason_text: string;
          removal: Omit<
            Database['public']['Tables']['story_revisions']['Row'],
            Database['public']['Tables']['story_revisions']['ComputedFields']
          >;
          story_row: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: string;
      };
      admin_raise_story_rating: {
        Args: {
          new_rating: Database['public']['Enums']['story_rating'];
          reason_given: string;
          target_story_id: string;
        };
        Returns: string;
      };
      admin_recent_picture_openings: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_record_appeal: {
        Args: { explanation: string; received_on: string; target_user_id: string };
        Returns: Json;
      };
      admin_record_story_change: {
        Args: {
          change_kind: string;
          reason_code: string;
          reason_text: string;
          statement_action: Database['public']['Enums']['statement_action'];
          story_row: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
          target_chapter_id: string;
          values_after: Json;
          values_before: Json;
        };
        Returns: string;
      };
      admin_reject_abuse_image: {
        Args: {
          account_message: string;
          hash_payload?: string;
          hash_signature?: string;
          note_text: string;
          picture_message: string;
          police_description: string;
          target_case_id: string;
        };
        Returns: Json;
      };
      admin_reject_picture: {
        Args: {
          message_to_person: string;
          note_text: string;
          reason_key: string;
          target_case_id: string;
        };
        Returns: boolean;
      };
      admin_reject_tag: { Args: { reason: string; tag_id: string }; Returns: number };
      admin_release_case: { Args: { target_case_id: string }; Returns: boolean };
      admin_remove_ad_blocked_category: {
        Args: { reason: string; target_key: string };
        Returns: undefined;
      };
      admin_remove_chapter_passage: {
        Args: {
          case_reference: string;
          occurrence: number;
          passage: string;
          reason_code: string;
          reason_text: string;
          target_chapter_id: string;
        };
        Returns: string;
      };
      admin_remove_class_gift: { Args: { gift_id: string; reason: string }; Returns: undefined };
      admin_remove_cms_entry: {
        Args: {
          content_kind: string;
          entry_key: string;
          language_code: string;
          market_code: string;
        };
        Returns: undefined;
      };
      admin_remove_custom_role: {
        Args: { reason_given: string; target_role_id: string };
        Returns: boolean;
      };
      admin_remove_join_prompt_promotion: { Args: { promotion_id: string }; Returns: undefined };
      admin_remove_name_word: { Args: { target_word_id: string }; Returns: boolean };
      admin_remove_nudge_word: { Args: { target_word_id: string }; Returns: boolean };
      admin_remove_on_call_shift: {
        Args: { reason_given: string; shift_id: string };
        Returns: boolean;
      };
      admin_remove_reserved_name: { Args: { target_name_id: string }; Returns: boolean };
      admin_remove_role: {
        Args: {
          reason_given: string;
          removed_role: Database['public']['Enums']['staff_role'];
          target_user_id: string;
        };
        Returns: boolean;
      };
      admin_remove_safety_contact: {
        Args: { reason_given: string; target_contact_id: string };
        Returns: boolean;
      };
      admin_remove_teacher_badge: {
        Args: { reason: string; teacher_handle: string };
        Returns: Json;
      };
      admin_removed_passage: { Args: { target_revision_id: string }; Returns: Json };
      admin_reply_mail: {
        Args: { body: string; is_note?: boolean; thread_reference: string };
        Returns: boolean;
      };
      admin_reply_support_ticket: {
        Args: { body: string; is_note?: boolean; ticket_number: number };
        Returns: boolean;
      };
      admin_request_customisation_change: {
        Args: { item: string; reason: string; reference: string };
        Returns: string;
      };
      admin_request_guide_review: { Args: { version_id: string }; Returns: undefined };
      admin_request_report_details: {
        Args: { question: string; report_reference: string };
        Returns: undefined;
      };
      admin_reset_interface_text: {
        Args: { locale: string; text_key: string };
        Returns: undefined;
      };
      admin_reset_pen_name: {
        Args: { reason_given: string; target_user_id: string };
        Returns: boolean;
      };
      admin_restore_cms_version: { Args: { version_id: string }; Returns: string };
      admin_restore_guide_version: { Args: { version_id: string }; Returns: string };
      admin_restore_interface_text: { Args: { version_id: string }; Returns: string };
      admin_restore_item: {
        Args: { reason_given: string; target_item_id: string };
        Returns: boolean;
      };
      admin_restore_landing_page_version: { Args: { version_id: string }; Returns: string };
      admin_restore_story_revision: {
        Args: { reason_code: string; reason_text: string; target_revision_id: string };
        Returns: string;
      };
      admin_reveal_email: { Args: { target_user_id: string }; Returns: string };
      admin_reveal_ticket_email: { Args: { ticket_number: number }; Returns: string };
      admin_reverse_abuse_image_decision: {
        Args: { outcome: string; reason_given: string; target_case_id: string };
        Returns: string;
      };
      admin_review_guide: {
        Args: { approved: boolean; review_note?: string; version_id: string };
        Returns: undefined;
      };
      admin_review_sponsor_campaign: {
        Args: {
          confirmed_checks: string[];
          decision: string;
          note: string;
          target_campaign_id: string;
        };
        Returns: undefined;
      };
      admin_revoke_certificate: { Args: { code: string; reason: string }; Returns: Json };
      admin_revoke_invite: {
        Args: { reason_given: string; target_invite_id: string };
        Returns: boolean;
      };
      admin_safety_contact_checks: {
        Args: Record<PropertyKey, never>;
        Returns: {
          check_month: string;
          closed_at: string;
          closed_by_handle: string;
          contact_count: number;
          country_code: string;
          still_to_confirm: number;
        }[];
      };
      admin_safety_contact_list: {
        Args: Record<PropertyKey, never>;
        Returns: {
          checked_by: string;
          confidence: string;
          country_code: string;
          id: string;
          kind: Database['public']['Enums']['safety_contact_kind'];
          label: string;
          last_checked_on: string;
          link: string;
          note: string;
          opening_hours: string;
          opening_hours_ro: string;
          phone_number: string;
          position: number;
        }[];
      };
      admin_safety_contact_warnings: {
        Args: Record<PropertyKey, never>;
        Returns: {
          country_code: string;
          days_since: number;
          id: string;
          label: string;
          last_checked_on: string;
        }[];
      };
      admin_save_age_rule: { Args: { reason: string; rule: Json }; Returns: string };
      admin_save_canned_reply: {
        Args: { body_en: string; body_ro: string; reply_id: string; title: string };
        Returns: string;
      };
      admin_save_classic_work: { Args: { details: Json; target_story_id?: string }; Returns: Json };
      admin_save_cms_draft: {
        Args: {
          content_kind: string;
          entry_key: string;
          language_code: string;
          market_code: string;
          new_content: Json;
          new_show_from?: string;
          new_show_until?: string;
        };
        Returns: string;
      };
      admin_save_contest: { Args: { details: Json; target_contest_id: string }; Returns: string[] };
      admin_save_custom_role: {
        Args: {
          new_areas: Json;
          new_description: string;
          new_name: string;
          reason_given: string;
          target_role_id: string;
        };
        Returns: string;
      };
      admin_save_forum: {
        Args: {
          accent: Database['public']['Enums']['forum_accent'];
          forum_id: string;
          icon?: string;
          is_pinned: boolean;
          names: Json;
          parent_id: string;
          slug: string;
          sort_position: number;
        };
        Returns: string;
      };
      admin_save_guide_draft: {
        Args: {
          content_kind: string;
          entry_key: string;
          language_code: string;
          new_content: Json;
          new_show_from?: string;
        };
        Returns: string;
      };
      admin_save_house_ad: { Args: { fields: Json; target_house_ad_id: string }; Returns: string };
      admin_save_interface_text: {
        Args: {
          brand_names: string[];
          file_placeholders: string[];
          locale: string;
          new_show_from?: string;
          new_text: string;
          text_key: string;
        };
        Returns: string;
      };
      admin_save_join_prompt_promotion: {
        Args: {
          new_ends_at?: string;
          new_placement?: string;
          new_shows_from?: string;
          new_words: string;
          promotion_id?: string;
          wanted_language: string;
        };
        Returns: string;
      };
      admin_save_landing_page_draft: {
        Args: {
          new_content: Json;
          new_show_from?: string;
          new_take_down_on?: string;
          target_page_id: string;
        };
        Returns: string;
      };
      admin_save_learning_step: { Args: { step: Json; target_day: number }; Returns: boolean };
      admin_save_live_session: { Args: { session: Json; session_id: string }; Returns: string };
      admin_save_names: { Args: { new_names: Json; wanted_language: string }; Returns: Json };
      admin_save_safety_contact: { Args: { contact: Json }; Returns: string };
      admin_save_sponsor: {
        Args: { sponsor_name: string; target_sponsor_id: string; website: string };
        Returns: string;
      };
      admin_save_sponsor_campaign: {
        Args: { fields: Json; target_campaign_id: string };
        Returns: Json;
      };
      admin_save_submission_call: { Args: { call: Json; call_id: string }; Returns: string };
      admin_save_writing_prompt: {
        Args: {
          campaign_slug?: string;
          ends_on?: string;
          other_words?: Json;
          prompt_en: string;
          prompt_id: string;
          prompt_kind?: string;
          prompt_ro: string;
          starts_on: string;
          tag_names?: Json;
        };
        Returns: string;
      };
      admin_search_audit_log: {
        Args: {
          action_prefix?: string;
          from_date?: string;
          page_number?: number;
          page_size?: number;
          staff_handle?: string;
          target_user_id?: string;
          to_date?: string;
        };
        Returns: Database['public']['CompositeTypes']['audit_log_row'][];
        SetofOptions: {
          from: '*';
          to: 'audit_log_row';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      admin_search_measures: { Args: { week_count?: number }; Returns: Json };
      admin_search_pages: {
        Args: Record<PropertyKey, never>;
        Returns: {
          address: string;
          content: Json;
          language_code: string;
          market_code: string;
          page_kind: string;
        }[];
      };
      admin_search_stories: {
        Args: {
          category_slug?: string;
          language_code?: string;
          only_minor_writers?: boolean;
          only_open_reports?: boolean;
          page_number?: number;
          readable_by?: string;
          search_text?: string;
          story_status?: string;
          wanted_rating?: Database['public']['Enums']['story_rating'];
        };
        Returns: Json;
      };
      admin_send_banned_copy: {
        Args: { note_text: string; target_user_id: string };
        Returns: undefined;
      };
      admin_send_data_request_parent_copy: {
        Args: { signature: string; target_request_id: string; token_hash: string };
        Returns: Json;
      };
      admin_set_ai_undisclosed_label: {
        Args: { reason_given: string; target_story_id: string };
        Returns: string;
      };
      admin_set_birth_date: {
        Args: { new_birth_date: string; reason_given: string; target_user_id: string };
        Returns: string;
      };
      admin_set_birthday: {
        Args: { reason_given: string; target_user_id: string; wanted_month?: number };
        Returns: boolean;
      };
      admin_set_brand_asset: {
        Args: {
          target_picture_id: string;
          target_slot: Database['public']['Enums']['brand_asset_slot'];
        };
        Returns: undefined;
      };
      admin_set_chapter_visibility: {
        Args: {
          reason_code: string;
          reason_text: string;
          target_chapter_id: string;
          wanted_visibility: string;
        };
        Returns: string;
      };
      admin_set_class_school: { Args: { school_name: string; slug: string }; Returns: Json };
      admin_set_classic_chapters: {
        Args: { chapter_list: Json; target_story_id: string };
        Returns: Json;
      };
      admin_set_classic_hidden_countries: {
        Args: { countries: string[]; target_story_id: string };
        Returns: Json;
      };
      admin_set_contest_placing: {
        Args: { target_entry_id: string; wanted_placing: string };
        Returns: undefined;
      };
      admin_set_custom_role_holder: {
        Args: {
          reason_given: string;
          should_hold: boolean;
          target_role_id: string;
          target_user_id: string;
        };
        Returns: boolean;
      };
      admin_set_evidence_hold: {
        Args: {
          evidence_id: string;
          police_name?: string;
          police_reference?: string;
          police_requested_on?: string;
          reason_given: string;
          should_hold: boolean;
        };
        Returns: boolean;
      };
      admin_set_featured_picks: {
        Args: { reason: string; story_ids: string[] };
        Returns: undefined;
      };
      admin_set_flag: { Args: { flag_key: string; turn_on: boolean }; Returns: boolean };
      admin_set_forum_rules_thread: {
        Args: { is_rules: boolean; reason: string; thread_number: number };
        Returns: undefined;
      };
      admin_set_forum_thread_next: {
        Args: { next_thread_number?: number; reason: string; thread_number: number };
        Returns: undefined;
      };
      admin_set_forum_thread_sticky: {
        Args: { is_sticky: boolean; reason: string; thread_number: number };
        Returns: undefined;
      };
      admin_set_help_group: { Args: { new_group: string; page_key: string }; Returns: undefined };
      admin_set_help_note: { Args: { page_keys: string[] }; Returns: undefined };
      admin_set_intern: {
        Args: { reason_given: string; should_be_intern: boolean; target_user_id: string };
        Returns: boolean;
      };
      admin_set_language_status: {
        Args: { language_code: string; new_status: Database['public']['Enums']['language_status'] };
        Returns: Database['public']['Enums']['language_status'];
      };
      admin_set_launch_date: { Args: { new_date: string }; Returns: string };
      admin_set_list_page_background: {
        Args: { list_key: string; list_kind: string; market: string; new_palette: string };
        Returns: undefined;
      };
      admin_set_list_page_line: {
        Args: { line_language: string; list_key: string; list_kind: string; new_line: string };
        Returns: undefined;
      };
      admin_set_mail_status: {
        Args: { new_status: string; thread_reference: string };
        Returns: boolean;
      };
      admin_set_market: {
        Args: {
          market_country: string;
          new_legal_check: Database['public']['Enums']['legal_check_status'];
          new_status: Database['public']['Enums']['market_status'];
        };
        Returns: Database['public']['Enums']['market_status'];
      };
      admin_set_member_detail: {
        Args: {
          detail_name: string;
          new_value: string;
          reason_given: string;
          target_user_id: string;
        };
        Returns: string;
      };
      admin_set_on_call_shift: {
        Args: {
          on_call_user_id: string;
          reason_given: string;
          shift_ends_at: string;
          shift_starts_at: string;
        };
        Returns: string;
      };
      admin_set_page_search_override: {
        Args: {
          new_description: string;
          new_title: string;
          page_path: string;
          words_language: string;
        };
        Returns: undefined;
      };
      admin_set_permission: {
        Args: {
          changed_permission: Database['public']['Enums']['staff_permission'];
          reason_given: string;
          should_hold: boolean;
          target_user_id: string;
        };
        Returns: boolean;
      };
      admin_set_prompt_picks: {
        Args: { prompt_id: string; reason: string; story_ids: string[] };
        Returns: undefined;
      };
      admin_set_prompt_picks_shown: { Args: { turn_on: boolean }; Returns: boolean };
      admin_set_setting: { Args: { new_value: Json; setting_key: string }; Returns: Json };
      admin_set_staff_languages: {
        Args: { language_codes: string[]; target_user_id: string };
        Returns: number;
      };
      admin_set_story_presentation: {
        Args: {
          reason_code: string;
          reason_text: string;
          story_part: string;
          target_story_id: string;
          wanted_state: string;
        };
        Returns: string;
      };
      admin_set_story_visibility: {
        Args: {
          reason_code: string;
          reason_text: string;
          target_story_id: string;
          wanted_visibility: string;
        };
        Returns: string;
      };
      admin_set_writer_follow_picks: {
        Args: { handles: string[]; reason: string };
        Returns: undefined;
      };
      admin_set_writer_spotlight_interview: {
        Args: { link: string; spotlight_id: string };
        Returns: boolean;
      };
      admin_set_writing_feature_shown: {
        Args: { feature_key: string; turn_on: boolean };
        Returns: boolean;
      };
      admin_sign_out_everywhere: {
        Args: { reason_given: string; target_user_id: string };
        Returns: number;
      };
      admin_sponsor_campaign_report: { Args: { target_campaign_id: string }; Returns: Json };
      admin_sponsor_campaigns: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_staff_recent_records: {
        Args: Record<PropertyKey, never>;
        Returns: {
          area: string;
          detail: string;
          kind: string;
          label: string;
          record_id: string;
        }[];
      };
      admin_staff_search: {
        Args: { query: string };
        Returns: {
          area: string;
          detail: string;
          is_exact: boolean;
          kind: string;
          label: string;
          record_id: string;
        }[];
      };
      admin_start_abuse_file_delete: { Args: { target_evidence_id: string }; Returns: Json };
      admin_story_change_target: {
        Args: { reason_code: string; reason_text: string; target_story_id: string };
        Returns: {
          ai_disclosure: Database['public']['Enums']['ai_disclosure'];
          ai_undisclosed_labelled_at: string | null;
          blurb: string;
          card_colour: string | null;
          category_id: string;
          class_only: boolean;
          class_space_id: string | null;
          classic_author_id: string | null;
          comment_audience: string;
          comments_enabled: boolean;
          comments_paused_until: string | null;
          completion_status: Database['public']['Enums']['completion_status'];
          content_note: string;
          context_note: string | null;
          context_note_views: NonNullable<Json>;
          cover_accent: string | null;
          cover_background: string | null;
          cover_design: string | null;
          cover_hidden_at: string | null;
          cover_kind: Database['public']['Enums']['cover_kind'];
          cover_square_path: string | null;
          cover_style: Database['public']['Enums']['cover_style'];
          cover_tall_path: string | null;
          cover_title_font: Database['public']['Enums']['cover_title_font'];
          created_at: string;
          deals_with_abuse_or_coercion: boolean;
          deleted_at: string | null;
          edition_of_story_id: string | null;
          first_published_at: string | null;
          first_published_year: number | null;
          genre_slugs: string[];
          hidden_in_countries: string[];
          id: string;
          is_app_only: boolean;
          is_fan_fiction: boolean;
          is_parody: boolean;
          language_code: string;
          last_chapter_published_at: string | null;
          mature_content: boolean;
          mood_slugs: string[];
          picture_sharing_enabled: boolean;
          play_cast: NonNullable<Json>;
          quote_cards_enabled: boolean;
          rank_badge_tag_ids: string[] | null;
          rating: Database['public']['Enums']['story_rating'];
          rating_reasons: Database['public']['Enums']['story_rating_reason'][];
          set_in_countries: string[];
          slug: string;
          title: string;
          title_hidden_at: string | null;
          updated_at: string;
          user_id: string;
          visibility: Database['public']['Enums']['story_visibility'];
          writing_prompt_id: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'stories';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      admin_story_cover_json: {
        Args: {
          story_row: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      admin_story_history_json: { Args: { target_story_id: string }; Returns: Json };
      admin_story_matches: {
        Args: {
          target: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
          wanted: string;
        };
        Returns: boolean;
      };
      admin_story_overview: { Args: { target_story_id: string }; Returns: Json };
      admin_story_owner_is_minor: { Args: { owner_id: string }; Returns: boolean };
      admin_story_part_state: {
        Args: {
          story_part: string;
          story_row: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: string;
      };
      admin_story_reason_ground: {
        Args: { reason_code: string };
        Returns: Database['public']['Enums']['statement_ground'];
      };
      admin_story_report_counts: { Args: { target_story_id: string }; Returns: Json };
      admin_story_row: {
        Args: {
          target: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      admin_story_settings_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      admin_story_status: {
        Args: {
          target: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: string;
      };
      admin_story_visibility: { Args: { target_story_id: string }; Returns: string };
      admin_submit_sponsor_campaign: { Args: { target_campaign_id: string }; Returns: undefined };
      admin_support_inbox: {
        Args: { assigned_filter?: string; status_filter?: string };
        Returns: {
          assigned_handle: string;
          assigned_to_me: boolean;
          category: Database['public']['Enums']['support_ticket_category'];
          channel: Database['public']['Enums']['support_ticket_channel'];
          close_reason: Database['public']['Enums']['support_ticket_close_reason'];
          created_at: string;
          email_only: boolean;
          first_replied_at: string;
          first_reply_due_at: string;
          last_message_at: string;
          message_count: number;
          number: number;
          priority: Database['public']['Enums']['support_ticket_priority'];
          requester_handle: string;
          status: Database['public']['Enums']['support_ticket_status'];
          subject: string;
        }[];
      };
      admin_support_ticket: { Args: { ticket_number: number }; Returns: Json };
      admin_support_view_counts: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_swap_chapter_words: {
        Args: {
          chapter_row: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
          original: string;
          replacement: string;
          starts_at: number;
        };
        Returns: undefined;
      };
      admin_teacher_checks: {
        Args: Record<PropertyKey, never>;
        Returns: {
          check_id: string;
          display_name: string;
          handle: string;
          has_proof: boolean;
          requested_at: string;
          school_domain: string;
          way: string;
        }[];
      };
      admin_teachers: {
        Args: Record<PropertyKey, never>;
        Returns: {
          badge_since: string;
          display_name: string;
          handle: string;
        }[];
      };
      admin_ticket_links: { Args: { ticket_number: number }; Returns: Json };
      admin_undeleted_abuse_images: {
        Args: { only_case_id?: string };
        Returns: {
          case_id: string;
          case_reference: string;
          evidence_id: string;
          may_open_case: boolean;
        }[];
      };
      admin_unlink_returning_user: {
        Args: { link_id: string; reason_given: string };
        Returns: boolean;
      };
      admin_unlock_forum_thread: {
        Args: { reason: string; thread_number: number };
        Returns: undefined;
      };
      admin_unmatched_notices: {
        Args: Record<PropertyKey, never>;
        Returns: {
          authority_name: string;
          content_url: string;
          deadline_at: string;
          explanation: string;
          kind: string;
          notice_id: string;
          reason: Database['public']['Enums']['report_reason'];
          received_at: string;
          reference: string;
        }[];
      };
      admin_unpublish_classic: {
        Args: { reason_given: string; target_story_id: string };
        Returns: Json;
      };
      admin_unpublish_guide: {
        Args: { content_kind: string; entry_key: string; language_code: string };
        Returns: undefined;
      };
      admin_update_classic_author: {
        Args: { changes: Json; reason_given: string; target_author_id: string };
        Returns: Json;
      };
      admin_update_support_ticket: {
        Args: { changes: Json; ticket_number: number };
        Returns: boolean;
      };
      admin_user_account: {
        Args: { target_user_id: string };
        Returns: {
          account_status: Database['public']['Enums']['account_status'];
          age_band: Database['public']['Enums']['age_band'];
          age_check_method: string;
          age_check_result: Database['public']['Enums']['age_check_result'];
          age_checked_at: string;
          email_masked: string;
          handle: string;
          joined_at: string;
          may_act: boolean;
          may_read_audit_log: boolean;
          may_reveal_email: boolean;
          may_view_sanctions: boolean;
          pen_name: string;
          staff_roles: Database['public']['Enums']['staff_role'][];
          user_id: string;
        }[];
      };
      admin_user_id_for_handle: { Args: { wanted_handle: string }; Returns: string };
      admin_user_lookup: {
        Args: { search_text: string };
        Returns: {
          account_status: Database['public']['Enums']['account_status'];
          age_check_result: Database['public']['Enums']['age_check_result'];
          age_checked_at: string;
          handle: string;
          matched_by: string;
          open_case_count: number;
          pen_name: string;
          sanction_kinds: Database['public']['Enums']['sanction_kind'][];
          staff_roles: Database['public']['Enums']['staff_role'][];
          user_id: string;
        }[];
      };
      admin_waiting_decision_email_count: { Args: Record<PropertyKey, never>; Returns: number };
      admin_waiting_link_pictures: { Args: Record<PropertyKey, never>; Returns: number };
      admin_waitlist: {
        Args: {
          page_offset?: number;
          page_size?: number;
          wanted_country?: string;
          wanted_interest?: string;
        };
        Returns: Json;
      };
      admin_withdraw_abuse_image_reversal: { Args: { target_case_id: string }; Returns: boolean };
      admin_withdraw_parental_consent: {
        Args: { reason_given: string; target_user_id: string };
        Returns: boolean;
      };
      admin_withdraw_spotlight_consent: {
        Args: { reason_given: string; target_user_id: string };
        Returns: boolean;
      };
      admin_writer_follow_picks: { Args: Record<PropertyKey, never>; Returns: Json };
      admin_writer_spotlights: {
        Args: Record<PropertyKey, never>;
        Returns: {
          answer: string;
          display_name: string;
          handle: string;
          interview_url: string;
          reason_en: string;
          reason_ro: string;
          spotlight_id: string;
          starts_on: string;
        }[];
      };
      admit_waitlist_entry: { Args: { how: string; target_entry_id: string }; Returns: boolean };
      ads_are_barred: { Args: { context: Json }; Returns: boolean };
      adult_check_needed_here: { Args: Record<PropertyKey, never>; Returns: boolean };
      adult_work_closed_words: { Args: { is_chapter: boolean; language: string }; Returns: string };
      age_band: {
        Args: Record<PropertyKey, never>;
        Returns: Database['public']['Enums']['age_band'];
      };
      age_band_for_age: {
        Args: { age: number; check_result: Database['public']['Enums']['age_check_result'] };
        Returns: Database['public']['Enums']['age_band'];
      };
      age_band_from_birth: {
        Args: {
          birth_month: number;
          birth_year: number;
          check_result: Database['public']['Enums']['age_check_result'];
          on_date: string;
        };
        Returns: Database['public']['Enums']['age_band'];
      };
      age_band_of: {
        Args: { person_id: string };
        Returns: Database['public']['Enums']['age_band'];
      };
      age_check_attempt_history: { Args: { target_user_id: string }; Returns: Json };
      age_check_can_ask_manual: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      age_check_can_start_for: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      age_check_deadline: { Args: { target_user_id: string }; Returns: string };
      age_check_email_claim: { Args: { batch_size?: number; worker_key: string }; Returns: Json };
      age_check_email_due: { Args: { target_user_id: string }; Returns: string };
      age_check_email_mark_sent: {
        Args: { kind: string; target_user_id: string; worker_key: string };
        Returns: boolean;
      };
      age_check_erasure_due_at: { Args: { target_user_id: string }; Returns: string };
      age_check_is_signed: { Args: { payload: string; signature: string }; Returns: boolean };
      age_check_last_day: { Args: { deadline: string }; Returns: string };
      age_check_numbers: { Args: Record<PropertyKey, never>; Returns: Json };
      age_check_result_value: {
        Args: {
          current_result: Database['public']['Enums']['age_check_result'];
          passed: boolean;
          threshold: number;
        };
        Returns: Database['public']['Enums']['age_check_result'];
      };
      age_check_threshold_for: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: number;
      };
      age_check_warning_end: { Args: { sent_at: string }; Returns: string };
      age_closing_problem: {
        Args: { chosen_reason: string; target_user_id: string };
        Returns: string;
      };
      age_on: { Args: { birth_date: string; on_date: string }; Returns: number };
      age_proof_can_send: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      age_proof_closing_at: { Args: { target_user_id: string }; Returns: string };
      age_proof_closing_due_at: { Args: { target_user_id: string }; Returns: string };
      age_proof_delete_by: { Args: { sent_at: string }; Returns: string };
      age_proof_open_allowed: { Args: { file_name: string }; Returns: boolean };
      age_proof_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      age_rule_for: {
        Args: { country_code: string; region_code?: string };
        Returns: {
          confidence: string;
          country_code: string;
          created_at: string;
          date_checked: string;
          id: string;
          legal_basis: string;
          minimum_age: number;
          name: string;
          notes: string;
          parental_consent_below: number;
          region_code: string;
          region_name: string;
          signup_blocked_below: number | null;
          source: string;
          status: string;
          updated_at: string;
        };
        SetofOptions: {
          from: '*';
          to: 'country_age_rules';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      age_rule_needs_review: {
        Args: {
          rule: Omit<
            Database['public']['Tables']['country_age_rules']['Row'],
            Database['public']['Tables']['country_age_rules']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      age_rule_outcome: {
        Args: {
          birth_month: number;
          birth_year: number;
          country_code: string;
          region_code?: string;
        };
        Returns: string;
      };
      age_rule_outcome_for_age: {
        Args: { age: number; country_code: string; region_code?: string };
        Returns: string;
      };
      age_warning_of: {
        Args: { target_user_id: string };
        Returns: Database['public']['CompositeTypes']['age_warning'];
        SetofOptions: {
          from: '*';
          to: 'age_warning';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      age_warning_over_at: { Args: { deadline: string; target_user_id: string }; Returns: string };
      ages_allow_messages: {
        Args: {
          first_person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
          second_person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      announce_writer_rank: {
        Args: { person_id: string; reached: Database['public']['Enums']['writer_rank'] };
        Returns: undefined;
      };
      another_appeals_decider_exists: { Args: Record<PropertyKey, never>; Returns: boolean };
      answer_age_check_ticket: {
        Args: {
          decision: string;
          deleted_on: string;
          is_for_birth_date?: boolean;
          person_id: string;
          reason: string;
        };
        Returns: undefined;
      };
      answer_data_request: {
        Args: { is_mine: boolean; request_reference: string };
        Returns: string;
      };
      answer_data_request_parent: { Args: { is_ours: boolean; token: string }; Returns: Json };
      answer_first_reader_request: {
        Args: { item_id: string; should_read: boolean };
        Returns: Json;
      };
      answer_home_comment_pick: { Args: { agrees: boolean; pick_id: string }; Returns: string };
      answer_message_request: {
        Args: { sender_handle: string; should_accept: boolean };
        Returns: Json;
      };
      answer_parental_consent: {
        Args: {
          allow_spotlight?: boolean;
          decision: string;
          page_language: string;
          signature: string;
          token: string;
        };
        Returns: Json;
      };
      answer_report_detail_request: {
        Args: { answer_text: string; target_request_id: string };
        Returns: undefined;
      };
      answer_reversed_appeals: {
        Args: {
          member_text: string;
          reversal: Omit<
            Database['public']['Tables']['abuse_image_reversals']['Row'],
            Database['public']['Tables']['abuse_image_reversals']['ComputedFields']
          >;
        };
        Returns: number;
      };
      answer_space_handover: { Args: { accept: boolean; slug: string }; Returns: Json };
      answer_space_moderator_invite: { Args: { accept: boolean; slug: string }; Returns: Json };
      answer_spotlight_consent: {
        Args: { decision: string; signature: string; token: string };
        Returns: Json;
      };
      answer_writer_spotlight: { Args: { agrees: boolean; spotlight_id: string }; Returns: string };
      app_leaves_out: {
        Args: { shown_rating: Database['public']['Enums']['story_rating']; writer_id: string };
        Returns: boolean;
      };
      appeal_needs_email: {
        Args: {
          target: Omit<
            Database['public']['Tables']['appeals']['Row'],
            Database['public']['Tables']['appeals']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      appeal_outcome_email_items: {
        Args: {
          queued: Omit<
            Database['public']['Tables']['email_outbox']['Row'],
            Database['public']['Tables']['email_outbox']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      apply_classic_author_changes: {
        Args: { changes: Json; from_staff: boolean; target_author_id: string };
        Returns: Json;
      };
      apply_series_join: {
        Args: { choices: Json; series_slug: string; story_slug: string };
        Returns: Json;
      };
      apply_support_change: {
        Args: {
          after_value: Json;
          before_value: Json;
          field: string;
          ticket: Omit<
            Database['public']['Tables']['support_tickets']['Row'],
            Database['public']['Tables']['support_tickets']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      archive_account_stories: {
        Args: { closed_at: string; target_user_id: string };
        Returns: number;
      };
      archive_class_space: { Args: { slug: string }; Returns: Json };
      archived_chapters_as_drafts: { Args: { archived_chapters: Json }; Returns: Json };
      archived_rows_for_restore: { Args: { document: Json; table_name: string }; Returns: Json };
      archived_story_as_draft: { Args: { archived_story: Json }; Returns: Json };
      archived_story_document: { Args: { archived_story_id: string }; Returns: Json };
      ask_for_link_picture: { Args: { story_slug: string }; Returns: undefined };
      atlas_book_for: { Args: { home_story_id: string; in_story_slug: string }; Returns: string };
      atlas_download: { Args: { story_slug: string; whole_series: boolean }; Returns: Json };
      atlas_download_story_rows: { Args: { target_story_id: string }; Returns: Json };
      atlas_fold: { Args: { value: string }; Returns: string };
      atlas_item_words: { Args: { target_item_id: string }; Returns: Json[] };
      atlas_picture_file_may_go: { Args: { object_name: string }; Returns: boolean };
      atlas_picture_is_public: { Args: { object_name: string }; Returns: boolean };
      atlas_picture_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      atlas_section_counts: { Args: { story_slug: string }; Returns: Json };
      atlas_snippet: { Args: { haystack: string; needle: string }; Returns: string };
      attach_notice_to_case: {
        Args: {
          new_notice: Omit<
            Database['public']['Tables']['public_notices']['Row'],
            Database['public']['Tables']['public_notices']['ComputedFields']
          >;
        };
        Returns: string;
      };
      attach_report_to_case: {
        Args: {
          new_report: Omit<
            Database['public']['Tables']['reports']['Row'],
            Database['public']['Tables']['reports']['ComputedFields']
          >;
        };
        Returns: string;
      };
      audit_log_rows: {
        Args: {
          action_prefix: string;
          from_date: string;
          row_limit: number;
          row_offset: number;
          staff_handle: string;
          target_user_id: string;
          to_date: string;
        };
        Returns: Database['public']['CompositeTypes']['audit_log_row'][];
        SetofOptions: {
          from: '*';
          to: 'audit_log_row';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      author_portrait_is_shown: { Args: { object_name: string }; Returns: boolean };
      author_portrait_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      auto_solve_support_tickets: { Args: Record<PropertyKey, never>; Returns: number };
      automatic_cover_background: { Args: { story_id: string }; Returns: string };
      avatar_recipe_valid: { Args: { recipe: Json }; Returns: boolean };
      avatar_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      ban_content_ends_at: {
        Args: {
          ban: Omit<
            Database['public']['Tables']['sanctions']['Row'],
            Database['public']['Tables']['sanctions']['ComputedFields']
          >;
        };
        Returns: string;
      };
      ban_has_second_yes: {
        Args: {
          message_to_person: string;
          note_text: string;
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      ban_reasons_json: { Args: { statement_reference: string }; Returns: Json };
      ban_record_ends_at: {
        Args: {
          ban: Omit<
            Database['public']['Tables']['sanctions']['Row'],
            Database['public']['Tables']['sanctions']['ComputedFields']
          >;
        };
        Returns: string;
      };
      ban_statement_of: {
        Args: { target_user_id: string };
        Returns: {
          action: Database['public']['Enums']['statement_action'];
          appeal_until: string;
          automated_decision: boolean;
          automated_detection: boolean;
          case_id: string | null;
          created_at: string;
          facts: string | null;
          ground: Database['public']['Enums']['statement_ground'];
          ground_key: string;
          id: string;
          issued_at: string;
          item_summary: string | null;
          item_type: Database['public']['Enums']['reportable_type'] | null;
          kept_text_at: string | null;
          kept_text_words: string | null;
          language: string;
          machine_translated: boolean;
          reference: string;
          restriction_ends_at: string | null;
          sanction_id: string | null;
          story_id: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'statements_of_reasons';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      banned_account_items: {
        Args: { target_user_id: string };
        Returns: {
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
        }[];
      };
      banned_content_terms: {
        Args: Record<PropertyKey, never>;
        Returns: {
          ends_at: string;
          user_id: string;
        }[];
      };
      banned_copies_waiting: {
        Args: Record<PropertyKey, never>;
        Returns: {
          checks: string[];
          due_on: string;
          owed_for: string;
          request_id: string;
          user_id: string;
        }[];
      };
      banned_copy_checks: { Args: { target_user_id: string }; Returns: string[] };
      banned_copy_email_items: { Args: { target_user_id: string }; Returns: Json };
      banned_copy_left_out: {
        Args: { target_user_id: string };
        Returns: {
          case_id: string;
          case_reference: string;
          chapter_position: number;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          reason: string;
          story_title: string;
        }[];
      };
      banned_copy_left_out_ids: {
        Args: { target_user_id: string };
        Returns: Record<string, unknown>;
      };
      banned_copy_left_out_json: { Args: { target_user_id: string }; Returns: Json };
      banned_copy_link: { Args: { token: string }; Returns: Json };
      banned_copy_link_by_token: {
        Args: { token: string };
        Returns: {
          checked_at: string | null;
          checked_by_user_id: string | null;
          checked_for: string[] | null;
          created_at: string;
          expires_at: string | null;
          id: string;
          opened_at: string | null;
          sanction_id: string;
          sent_at: string | null;
          token_hash: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'banned_account_copy_links';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      banned_copy_link_state: {
        Args: {
          link: Omit<
            Database['public']['Tables']['banned_account_copy_links']['Row'],
            Database['public']['Tables']['banned_account_copy_links']['ComputedFields']
          >;
        };
        Returns: string;
      };
      banned_copy_may_go: {
        Args: { checked_at: string; checked_for: string[]; target_user_id: string };
        Returns: boolean;
      };
      banned_copy_picture_allowed: { Args: { object_name: string }; Returns: boolean };
      banned_deletion_date: { Args: { deadline: string }; Returns: string };
      banned_deletion_email_items: {
        Args: { is_for_parent: boolean; target_user_id: string };
        Returns: Json;
      };
      banned_deletion_json: {
        Args: { is_for_parent: boolean; target_user_id: string };
        Returns: Json;
      };
      banned_deletion_waits: { Args: { target_user_id: string }; Returns: string[] };
      banned_email_hash: { Args: { email: string }; Returns: string };
      because_you_read: { Args: Record<PropertyKey, never>; Returns: Json };
      begin_age_check: {
        Args: { signature: string; threshold: number; yoti_session_id: string };
        Returns: Json;
      };
      begin_guardian_age_proof: {
        Args: { guardian_email: string; language: string; signature: string; token_hash: string };
        Returns: Json;
      };
      begin_parental_consent: {
        Args: { language: string; parent_email: string; signature: string; token_hash: string };
        Returns: Json;
      };
      begin_spotlight_request: { Args: { signature: string; token_hash: string }; Returns: Json };
      begin_teacher_email_check: {
        Args: { school_domain: string; signature: string; token_hash: string };
        Returns: Json;
      };
      best_edition_id: {
        Args: { first_edition_id: string; wanted_languages: string[] };
        Returns: string;
      };
      bio_for_caller: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: string;
      };
      birth_date_needs_proof: {
        Args: { new_birth_date: string; target_user_id: string };
        Returns: boolean;
      };
      birth_date_problem: { Args: { typed_date: string }; Returns: string };
      birth_year_needs_month: { Args: { birth_year: number; on_date: string }; Returns: boolean };
      birth_year_needs_month_where: {
        Args: { birth_year: number; country_code: string; on_date: string; region_code?: string };
        Returns: boolean;
      };
      blank_old_scrambled_ips: { Args: Record<PropertyKey, never>; Returns: number };
      block_space_member: {
        Args: { handle: string; reason?: string; slug: string };
        Returns: Json;
      };
      body_without_lost_pictures: { Args: { body: string; writer_id: string }; Returns: string };
      book_bible_entries: {
        Args: { target_story_id: string };
        Returns: {
          body: string;
          created_at: string;
          id: string;
          is_private: boolean;
          section_id: string;
          series_id: string | null;
          show_from_chapter_id: string | null;
          story_id: string;
          tags: string[];
          title: string;
          updated_at: string;
          user_id: string;
        }[];
        SetofOptions: {
          from: '*';
          to: 'story_bible_entries';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      book_bible_sections: {
        Args: { target_story_id: string };
        Returns: {
          created_at: string;
          id: string;
          is_private: boolean;
          name: string;
          position: number;
          preset: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        }[];
        SetofOptions: {
          from: '*';
          to: 'story_bible_sections';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      book_characters: {
        Args: { target_story_id: string };
        Returns: {
          created_at: string;
          custom_values: NonNullable<Json>;
          first_appearance_chapter_id: string | null;
          gender: string | null;
          id: string;
          is_private: boolean;
          map_x: number | null;
          map_y: number | null;
          name: string;
          picture_alt: string;
          picture_id: string | null;
          public_sheet_parts: string[];
          role: string;
          series_id: string | null;
          sheet: NonNullable<Json>;
          show_from_chapter_id: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        }[];
        SetofOptions: {
          from: '*';
          to: 'story_characters';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      book_ideas: {
        Args: { target_story_id: string };
        Returns: {
          body: string;
          created_at: string;
          done_at: string | null;
          id: string;
          kind: string;
          outcome: string;
          series_id: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        }[];
        SetofOptions: {
          from: '*';
          to: 'story_ideas';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      book_relationships: {
        Args: { target_story_id: string };
        Returns: {
          cousin_degree: number | null;
          cousin_removed: number | null;
          created_at: string;
          custom_label: string;
          from_character_id: string;
          id: string;
          is_private: boolean;
          kind: string;
          note: string;
          reverse_label: string;
          series_id: string | null;
          show_from_chapter_id: string | null;
          story_id: string;
          to_character_id: string;
          updated_at: string;
          user_id: string;
        }[];
        SetofOptions: {
          from: '*';
          to: 'story_character_relationships';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      book_section_for: { Args: { book_id: string; section_id: string }; Returns: string };
      book_series_id: { Args: { target_story_id: string }; Returns: string };
      book_series_json: { Args: { target_story_id: string }; Returns: Json };
      book_shows_item: {
        Args: { book_id: string; item_id: string; item_kind: string };
        Returns: boolean;
      };
      booked_sponsor_ad_for_slot: {
        Args: { context: Json; used_keys: string[]; wanted_slot_key: string };
        Returns: Json;
      };
      bootstrap_first_owner: { Args: { target_user_id: string }; Returns: undefined };
      boxes_of_layout: { Args: { chapter_layout: string; fields: Json }; Returns: Json };
      boxes_without_lost_pictures: { Args: { fields: Json; writer_id: string }; Returns: Json };
      brand_assets_published: {
        Args: Record<PropertyKey, never>;
        Returns: {
          bucket: string;
          path: string;
          slot: Database['public']['Enums']['brand_asset_slot'];
        }[];
      };
      brand_picture_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      brand_shown_picture: {
        Args: {
          brand_row: Omit<
            Database['public']['Tables']['brand_assets']['Row'],
            Database['public']['Tables']['brand_assets']['ComputedFields']
          >;
        };
        Returns: string;
      };
      brand_slot_json: {
        Args: {
          brand_row: Omit<
            Database['public']['Tables']['brand_assets']['Row'],
            Database['public']['Tables']['brand_assets']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      browse_stories: {
        Args: {
          category_slug?: string;
          completion?: Database['public']['Enums']['completion_status'];
          genre_slug?: string;
          highest_rating?: Database['public']['Enums']['story_rating'];
          language?: string;
          languages_first?: string;
          left_out_labels?: Database['public']['Enums']['story_rating_reason'][];
          list_key?: string;
          list_kind: string;
          mood_slug?: string;
          page_offset?: number;
          page_size?: number;
          popular_in?: string;
          query_meaning?: string;
          sort_order?: string;
          story_length?: string;
          story_rating?: Database['public']['Enums']['story_rating'];
        };
        Returns: Json;
      };
      call_log_entry_is_valid: { Args: { entry: Json }; Returns: boolean };
      call_log_outcome_of: { Args: { status_code: number }; Returns: string };
      call_log_room_left: { Args: { caller_id: string }; Returns: number };
      call_log_time_of: { Args: { raw_time: string }; Returns: string };
      caller_profile_for_teacher_check: {
        Args: Record<PropertyKey, never>;
        Returns: {
          adults_may_message: boolean;
          age_check_method: Database['public']['Enums']['age_check_method'] | null;
          age_check_result: Database['public']['Enums']['age_check_result'];
          age_checked_at: string | null;
          age_country_email_due_at: string | null;
          age_email_claimed_at: string | null;
          age_warning_sent_at: string | null;
          age_warning_sent_for: string | null;
          appearance_saved_at: string | null;
          avatar_picture_id: string | null;
          avatar_recipe: Json | null;
          bio: string;
          birth_date: string | null;
          birth_month: number | null;
          birth_year: number | null;
          birthday_month: number | null;
          checks_personal_details: boolean | null;
          colour_mode: string;
          confirm_reminder_attempts: number;
          confirm_reminder_claimed_at: string | null;
          confirm_reminder_sent_at: string | null;
          consent_grace_until: string | null;
          country_chosen_at: string | null;
          country_code: string | null;
          created_at: string;
          deleted_at: string | null;
          founding_member_since: string | null;
          handle: string | null;
          handle_changed_at: string | null;
          handle_skeleton: string | null;
          handle_slug: string | null;
          headline: string;
          high_contrast: boolean;
          highest_rank_notified: Database['public']['Enums']['writer_rank'] | null;
          id: string;
          initials_colour: string;
          is_staff_account: boolean;
          last_active_at: string | null;
          legal_region_code: string;
          less_motion: boolean;
          library_visible_to: Database['public']['Enums']['library_audience'];
          locale: string;
          look: string;
          marketing_email_opt_in: boolean;
          mature_content_ok_at: string | null;
          message_emails_on: boolean | null;
          message_quiet_from: string | null;
          message_quiet_hours_on: boolean | null;
          message_quiet_until: string | null;
          messages_from: Database['public']['Enums']['message_audience'] | null;
          onboarded_at: string | null;
          pen_name: string | null;
          pen_name_changed_at: string | null;
          pro_reason: string | null;
          pro_until: string | null;
          profile_visible_to: Database['public']['Enums']['profile_audience'] | null;
          reading_languages: string[] | null;
          region_code: string | null;
          rules_walkthrough_seen_at: string | null;
          shows_in_writing_now: boolean | null;
          shows_online_status: boolean;
          shows_reader_level: boolean;
          shows_stories_in_search: boolean | null;
          signature: string | null;
          signature_picture_id: string | null;
          suggest_me: boolean | null;
          suggests_from_reading: boolean | null;
          teacher_badge_since: string | null;
          time_zone: string | null;
          updated_at: string;
          website_url: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'profiles';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      can_message: { Args: { recipient_id: string; sender_id: string }; Returns: boolean };
      can_use_premium: { Args: { feature: string }; Returns: boolean };
      cancel_account_deletion: { Args: Record<PropertyKey, never>; Returns: Json };
      cancel_schedule: { Args: { chapter_code: string }; Returns: Json };
      cancel_social_sign_up: { Args: Record<PropertyKey, never>; Returns: undefined };
      cancel_space_handover: { Args: { slug: string }; Returns: Json };
      canned_reply_body: {
        Args: {
          reply: Omit<
            Database['public']['Tables']['support_canned_replies']['Row'],
            Database['public']['Tables']['support_canned_replies']['ComputedFields']
          >;
          wanted_language: string;
        };
        Returns: string;
      };
      carry_out_abuse_image_reversal: {
        Args: {
          is_alone: boolean;
          reversal: Omit<
            Database['public']['Tables']['abuse_image_reversals']['Row'],
            Database['public']['Tables']['abuse_image_reversals']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      case_for_links: {
        Args: { must_act: boolean; target_case_id: string };
        Returns: {
          ban_asked_at: string | null;
          ban_asked_by_user_id: string | null;
          claimed_at: string | null;
          claimed_by_user_id: string | null;
          created_at: string;
          deadline_at: string;
          decided_at: string | null;
          decided_by_user_id: string | null;
          decision: Database['public']['Enums']['moderation_action'] | null;
          disabled_at: string | null;
          id: string;
          is_safeguarding: boolean;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          preserve_until: string | null;
          received_at: string;
          reference: string;
          report_count: number;
          reporter_under_18: boolean;
          source: Database['public']['Enums']['case_source'];
          status: Database['public']['Enums']['case_status'];
          tier: Database['public']['Enums']['case_tier'];
          top_reason: Database['public']['Enums']['report_reason'] | null;
          translated_at: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'cases';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      case_is_still_needed: { Args: { target_case_id: string }; Returns: boolean };
      case_item_content: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      case_item_is_deleted: {
        Args: { item_id: string; item_type: Database['public']['Enums']['reportable_type'] };
        Returns: boolean;
      };
      case_item_parts: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: {
          part: Json;
          place: number;
        }[];
      };
      case_item_words: {
        Args: { item_id: string; item_type: Database['public']['Enums']['reportable_type'] };
        Returns: Json;
      };
      case_kept_parts: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: {
          part: Json;
          place: number;
        }[];
      };
      case_matches_queue_filters: {
        Args: {
          claimed_filter: string;
          reason_filter: Database['public']['Enums']['report_reason'];
          reported_handle: string;
          search_text: string;
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      case_record_ends_at: { Args: { target_case_id: string }; Returns: string };
      case_restriction_reason: { Args: { case_reference: string }; Returns: string };
      case_translation_part: {
        Args: { is_reported: boolean; longest: number; part_kind: string; words: string };
        Returns: Json;
      };
      case_translation_parts: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      case_was_overturned: { Args: { target_case_id: string }; Returns: boolean };
      case_words_hash: { Args: { item_words: Json }; Returns: string };
      cases_by_tier: { Args: { window_days: number }; Returns: Json };
      certificate_class_for_teacher: {
        Args: { slug: string };
        Returns: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at: string | null;
          banner: Database['public']['Enums']['space_banner'];
          banner_picture_id: string | null;
          class_grade: number | null;
          class_points_on: boolean;
          created_at: string;
          crest_picture_id: string | null;
          deleted_at: string | null;
          description: string;
          handover_offered_at: string | null;
          handover_to_user_id: string | null;
          icon: string;
          id: string;
          joining: Database['public']['Enums']['space_joining'];
          kind: Database['public']['Enums']['space_kind'];
          locks_at: string | null;
          logo_picture_id: string | null;
          name: string;
          name_key: string;
          posting: Database['public']['Enums']['space_posting'];
          readers: Database['public']['Enums']['space_readers'];
          rules: string;
          school_name: string | null;
          slug: string;
          updated_at: string;
          user_id: string;
          welcome_note: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'spaces';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      certificate_crest_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['certificates']['Row'],
            Database['public']['Tables']['certificates']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      certificate_look_from: { Args: { look: Json }; Returns: Record<string, unknown> };
      certificate_result_from: {
        Args: { typed: string };
        Returns: Database['public']['Enums']['certificate_result'];
      };
      certificate_shown_name: {
        Args: {
          target: Omit<
            Database['public']['Tables']['certificates']['Row'],
            Database['public']['Tables']['certificates']['ComputedFields']
          >;
        };
        Returns: string;
      };
      certificate_status: {
        Args: {
          target: Omit<
            Database['public']['Tables']['certificates']['Row'],
            Database['public']['Tables']['certificates']['ComputedFields']
          >;
        };
        Returns: string;
      };
      certificate_student_id: {
        Args: {
          space: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
          typed_handle: string;
        };
        Returns: string;
      };
      change_character_relationship: {
        Args: {
          cousin_degree?: number;
          cousin_removed?: number;
          custom_label: string;
          first_character_id: string;
          note: string;
          relationship_id: string;
          relationship_kind: string;
          reverse_label?: string;
        };
        Returns: Json;
      };
      change_is_too_soon: {
        Args: { last_changed_at: string; setting_key: string };
        Returns: boolean;
      };
      chapter_blocks: {
        Args: { body: string };
        Returns: {
          block_number: number;
          block_text: string;
        }[];
      };
      chapter_code: { Args: Record<PropertyKey, never>; Returns: string };
      chapter_comments: {
        Args: {
          chapter_code: string;
          oldest_first?: boolean;
          page_after?: string;
          story_slug: string;
        };
        Returns: Json;
      };
      chapter_embed_references: {
        Args: { body: string };
        Returns: {
          embed_id: string;
        }[];
      };
      chapter_embed_states: { Args: { body: string; owner_id: string }; Returns: Json };
      chapter_followers_to_tell: { Args: { chapter_code: string }; Returns: number };
      chapter_gate_outcome: {
        Args: {
          chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
        };
        Returns: string;
      };
      chapter_is_readable: { Args: { chapter_id: string }; Returns: boolean };
      chapter_kind_number_through: {
        Args: { target_story_id: string; through_position: number };
        Returns: number;
      };
      chapter_kind_place_json: { Args: { target_chapter_id: string }; Returns: Json };
      chapter_kinds: { Args: Record<PropertyKey, never>; Returns: string[] };
      chapter_like_count_of: { Args: { target_chapter_id: string }; Returns: number };
      chapter_like_state: { Args: { chapter_code: string; story_slug: string }; Returns: Json };
      chapter_like_totals: {
        Args: Record<PropertyKey, never>;
        Returns: {
          chapter_id: string;
          like_count: number;
          likes_last_7_days: number;
          story_id: string;
        }[];
      };
      chapter_line_count: { Args: { draft: string }; Returns: number };
      chapter_move_notes: {
        Args: { story_slug: string };
        Returns: {
          chapter_code: string;
          moved_at: string;
          was_picked: boolean;
          was_position: number;
        }[];
      };
      chapter_number_through: {
        Args: { target_story_id: string; through_position: number };
        Returns: number;
      };
      chapter_of_story: {
        Args: { chapter_code: string; target_story_id: string };
        Returns: string;
      };
      chapter_own_rating_shown: {
        Args: {
          chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
        };
        Returns: Database['public']['Enums']['story_rating'];
      };
      chapter_paragraphs: {
        Args: { body: string };
        Returns: {
          block_number: number;
          paragraph_key: string;
        }[];
      };
      chapter_picture_may_show: {
        Args: {
          picture: Omit<
            Database['public']['Tables']['picture_checks']['Row'],
            Database['public']['Tables']['picture_checks']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      chapter_picture_references: {
        Args: { body: string };
        Returns: {
          alt_text: string;
          picture_id: string;
        }[];
      };
      chapter_picture_states: { Args: { body: string; owner_id: string }; Returns: Json };
      chapter_picture_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      chapter_place: {
        Args: { target_chapter_id: string };
        Returns: {
          number: number;
          total: number;
        }[];
      };
      chapter_plan: { Args: { chapter_code: string }; Returns: Json };
      chapter_positions: { Args: { target_story_id: string }; Returns: Json };
      chapter_publish_now: {
        Args: {
          chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      chapter_rating_shown: {
        Args: {
          chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: Database['public']['Enums']['story_rating'];
      };
      chapter_readers_reached_end: { Args: { target_chapter_id: string }; Returns: number };
      chapter_scenes_json: { Args: { target_chapter_id: string }; Returns: Json };
      chapter_shows_picture: {
        Args: { target_chapter_id: string; target_picture_id: string };
        Returns: boolean;
      };
      chapter_translation_source: { Args: { chapter_code: string }; Returns: Json };
      character_appearances: {
        Args: { character_id: string; in_story_slug?: string };
        Returns: Json;
      };
      character_json: {
        Args: {
          target_character: Omit<
            Database['public']['Tables']['story_characters']['Row'],
            Database['public']['Tables']['story_characters']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      character_link_names: {
        Args: {
          target_character: Omit<
            Database['public']['Tables']['story_characters']['Row'],
            Database['public']['Tables']['story_characters']['ComputedFields']
          >;
        };
        Returns: string[];
      };
      character_mentions: { Args: { character_id: string; in_story_slug?: string }; Returns: Json };
      character_name_card: { Args: { wanted_id: number; wanted_language: string }; Returns: Json };
      character_name_letter: { Args: { name: string; own_letters: Json }; Returns: string };
      character_name_sitemap_paths: {
        Args: Record<PropertyKey, never>;
        Returns: {
          changed_on: string;
          path: string;
        }[];
      };
      character_names_list: {
        Args: {
          name_language: string;
          name_letter?: string;
          page_number?: number;
          wanted_kind: string;
          wanted_language: string;
        };
        Returns: Json;
      };
      character_names_page: {
        Args: { name_language?: string; wanted_kind: string; wanted_language: string };
        Returns: Json;
      };
      character_names_page_size: { Args: Record<PropertyKey, never>; Returns: number };
      character_of_story: {
        Args: { character_id: string; target_story_id: string };
        Returns: string;
      };
      character_part_keys: { Args: { parts: string[] }; Returns: string[] };
      character_sheet_keys: { Args: Record<PropertyKey, never>; Returns: string[] };
      chat_cleared_at: { Args: { chat_id: string; person_id: string }; Returns: string };
      chat_partner_story: { Args: { partner_id: string }; Returns: Json };
      check_bible_text: { Args: { body: string }; Returns: string };
      check_birth_date_of_proof: {
        Args: {
          corrected_birth_date: string;
          decision: string;
          reason_given: string;
          request: Omit<
            Database['public']['Tables']['manual_age_checks']['Row'],
            Database['public']['Tables']['manual_age_checks']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      check_birthday: { Args: { wanted_month: number }; Returns: undefined };
      check_certificate_class: {
        Args: {
          space: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      check_chapter_embeds: { Args: { body: string; owner_id: string }; Returns: undefined };
      check_chapter_pictures: { Args: { body: string; owner_id: string }; Returns: undefined };
      check_chapter_text: { Args: { body: string }; Returns: string };
      check_chapter_text_for_language: {
        Args: { body: string; language_code: string };
        Returns: string;
      };
      check_character_texts: { Args: { allowed_keys: string[]; texts: Json }; Returns: undefined };
      check_class_certificate_result: {
        Args: {
          clean_programme: string;
          space: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
          student_id: string;
          wanted_result: Database['public']['Enums']['certificate_result'];
        };
        Returns: undefined;
      };
      check_class_criteria: { Args: { criteria: Json }; Returns: Json };
      check_class_note: { Args: { longest: number; value: string }; Returns: string };
      check_class_plain_text: {
        Args: { failure_hint: string; longest: number; value: string };
        Returns: string;
      };
      check_comment_text: { Args: { body: string }; Returns: string };
      check_custom_value_keys: {
        Args: { custom: Json; target_story_id: string };
        Returns: undefined;
      };
      check_forum_post_text: { Args: { body: string }; Returns: string };
      check_forum_thread_title: { Args: { title: string }; Returns: string };
      check_handle: { Args: { candidate: string }; Returns: string };
      check_invite: { Args: { code: string }; Returns: string };
      check_last_chapter_mark: { Args: { target_story_id: string }; Returns: undefined };
      check_open_licence_details: { Args: { details: Json }; Returns: undefined };
      check_pen_name: { Args: { candidate: string }; Returns: string };
      check_space_text: { Args: { field: string; value: string }; Returns: string };
      check_story_basics: {
        Args: {
          category_slug: string;
          clean_blurb: string;
          clean_title: string;
          language_code: string;
        };
        Returns: string;
      };
      check_story_cover: { Args: { cover: Json }; Returns: undefined };
      check_story_labels: { Args: { labels: Json }; Returns: undefined };
      checked_layout_fields: {
        Args: { chapter_layout: string; fields: Json; writer_id: string };
        Returns: Json;
      };
      checks_personal_details_of: {
        Args: {
          target: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      child_image_cases_of: {
        Args: { target_user_id: string };
        Returns: {
          ban_asked_at: string | null;
          ban_asked_by_user_id: string | null;
          claimed_at: string | null;
          claimed_by_user_id: string | null;
          created_at: string;
          deadline_at: string;
          decided_at: string | null;
          decided_by_user_id: string | null;
          decision: Database['public']['Enums']['moderation_action'] | null;
          disabled_at: string | null;
          id: string;
          is_safeguarding: boolean;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          preserve_until: string | null;
          received_at: string;
          reference: string;
          report_count: number;
          reporter_under_18: boolean;
          source: Database['public']['Enums']['case_source'];
          status: Database['public']['Enums']['case_status'];
          tier: Database['public']['Enums']['case_tier'];
          top_reason: Database['public']['Enums']['report_reason'] | null;
          translated_at: string | null;
          updated_at: string;
          user_id: string;
        }[];
        SetofOptions: {
          from: '*';
          to: 'cases';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      child_image_last_news: { Args: { target_user_id: string }; Returns: string };
      claim_story_archive: { Args: { birth_year: number; known_name: string }; Returns: Json };
      class_certificate_crest: { Args: { slug: string }; Returns: Json };
      class_certificates: { Args: { slug: string }; Returns: Json };
      class_chapter_points: { Args: { target_chapter_id: string }; Returns: Json };
      class_competition_card_json: {
        Args: {
          competition: Omit<
            Database['public']['Tables']['class_competitions']['Row'],
            Database['public']['Tables']['class_competitions']['ComputedFields']
          >;
          is_teacher: boolean;
        };
        Returns: Json;
      };
      class_competition_class_points: {
        Args: {
          competition: Omit<
            Database['public']['Tables']['class_competitions']['Row'],
            Database['public']['Tables']['class_competitions']['ComputedFields']
          >;
          pupil_id: string;
        };
        Returns: number;
      };
      class_competition_criteria_json: { Args: { target_competition_id: string }; Returns: Json };
      class_competition_entrant_id: {
        Args: {
          competition: Omit<
            Database['public']['Tables']['class_competitions']['Row'],
            Database['public']['Tables']['class_competitions']['ComputedFields']
          >;
          typed_handle: string;
        };
        Returns: string;
      };
      class_competition_for_pupil: {
        Args: { target_competition_id: string };
        Returns: {
          created_at: string;
          ended_at: string | null;
          ends_at: string;
          ends_on: string;
          id: string;
          name: string;
          published_at: string | null;
          space_id: string;
          starts_at: string;
          starts_on: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'class_competitions';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      class_competition_for_teacher: {
        Args: { target_competition_id: string };
        Returns: {
          created_at: string;
          ended_at: string | null;
          ends_at: string;
          ends_on: string;
          id: string;
          name: string;
          published_at: string | null;
          space_id: string;
          starts_at: string;
          starts_on: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'class_competitions';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      class_competition_is_scored: {
        Args: {
          competition: Omit<
            Database['public']['Tables']['class_competitions']['Row'],
            Database['public']['Tables']['class_competitions']['ComputedFields']
          >;
          pupil_id: string;
        };
        Returns: boolean;
      };
      class_competition_last_day: {
        Args: {
          target: Omit<
            Database['public']['Tables']['class_competitions']['Row'],
            Database['public']['Tables']['class_competitions']['ComputedFields']
          >;
        };
        Returns: string;
      };
      class_competition_log_details: {
        Args: {
          competition: Omit<
            Database['public']['Tables']['class_competitions']['Row'],
            Database['public']['Tables']['class_competitions']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      class_competition_phase: {
        Args: {
          target: Omit<
            Database['public']['Tables']['class_competitions']['Row'],
            Database['public']['Tables']['class_competitions']['ComputedFields']
          >;
        };
        Returns: string;
      };
      class_competition_running_json: {
        Args: {
          competition: Omit<
            Database['public']['Tables']['class_competitions']['Row'],
            Database['public']['Tables']['class_competitions']['ComputedFields']
          >;
          is_teacher: boolean;
          space: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      class_competition_scoring: { Args: { target_competition_id: string }; Returns: Json };
      class_competitions: { Args: { slug: string }; Returns: Json };
      class_invite: { Args: { slug: string }; Returns: Json };
      class_invite_opens_sign_up: { Args: { code: string }; Returns: boolean };
      class_invite_preview: { Args: { code: string }; Returns: Json };
      class_invite_row: {
        Args: { code: string };
        Returns: {
          code_hash: string;
          created_at: string;
          expires_at: string;
          id: string;
          link_code: string | null;
          max_uses: number;
          note: string | null;
          purpose: string;
          revoked_at: string | null;
          space_id: string | null;
          updated_at: string;
          use_count: number;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'invites';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      class_points_chapter_space: {
        Args: { target_chapter_id: string };
        Returns: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at: string | null;
          banner: Database['public']['Enums']['space_banner'];
          banner_picture_id: string | null;
          class_grade: number | null;
          class_points_on: boolean;
          created_at: string;
          crest_picture_id: string | null;
          deleted_at: string | null;
          description: string;
          handover_offered_at: string | null;
          handover_to_user_id: string | null;
          icon: string;
          id: string;
          joining: Database['public']['Enums']['space_joining'];
          kind: Database['public']['Enums']['space_kind'];
          locks_at: string | null;
          logo_picture_id: string | null;
          name: string;
          name_key: string;
          posting: Database['public']['Enums']['space_posting'];
          readers: Database['public']['Enums']['space_readers'];
          rules: string;
          school_name: string | null;
          slug: string;
          updated_at: string;
          user_id: string;
          welcome_note: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'spaces';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      class_points_given_this_week: {
        Args: { class_id: string; giver_user_id: string; week: string };
        Returns: Json;
      };
      class_points_is_pupil: {
        Args: {
          person_id: string;
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      class_points_number: { Args: { fallback: number; setting_key: string }; Returns: number };
      class_points_spent: {
        Args: { giver_id: string; skip_chapter_id?: string; target_space_id: string; week: string };
        Returns: number;
      };
      class_points_summary: { Args: { slug: string }; Returns: Json };
      class_points_table: { Args: { slug: string }; Returns: Json };
      class_points_week_start: { Args: { moment?: string }; Returns: string };
      class_space_assignments: { Args: { slug: string }; Returns: Json };
      class_space_for_invites: {
        Args: { target_slug: string };
        Returns: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at: string | null;
          banner: Database['public']['Enums']['space_banner'];
          banner_picture_id: string | null;
          class_grade: number | null;
          class_points_on: boolean;
          created_at: string;
          crest_picture_id: string | null;
          deleted_at: string | null;
          description: string;
          handover_offered_at: string | null;
          handover_to_user_id: string | null;
          icon: string;
          id: string;
          joining: Database['public']['Enums']['space_joining'];
          kind: Database['public']['Enums']['space_kind'];
          locks_at: string | null;
          logo_picture_id: string | null;
          name: string;
          name_key: string;
          posting: Database['public']['Enums']['space_posting'];
          readers: Database['public']['Enums']['space_readers'];
          rules: string;
          school_name: string | null;
          slug: string;
          updated_at: string;
          user_id: string;
          welcome_note: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'spaces';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      class_space_of_thread: {
        Args: { target_thread_id: string };
        Returns: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at: string | null;
          banner: Database['public']['Enums']['space_banner'];
          banner_picture_id: string | null;
          class_grade: number | null;
          class_points_on: boolean;
          created_at: string;
          crest_picture_id: string | null;
          deleted_at: string | null;
          description: string;
          handover_offered_at: string | null;
          handover_to_user_id: string | null;
          icon: string;
          id: string;
          joining: Database['public']['Enums']['space_joining'];
          kind: Database['public']['Enums']['space_kind'];
          locks_at: string | null;
          logo_picture_id: string | null;
          name: string;
          name_key: string;
          posting: Database['public']['Enums']['space_posting'];
          readers: Database['public']['Enums']['space_readers'];
          rules: string;
          school_name: string | null;
          slug: string;
          updated_at: string;
          user_id: string;
          welcome_note: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'spaces';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      class_space_stories: { Args: { slug: string }; Returns: Json };
      class_teacher_points_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['class_teacher_points']['Row'],
            Database['public']['Tables']['class_teacher_points']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      class_teacher_points_locked: {
        Args: { chapter_id: string; class_id: string };
        Returns: boolean;
      };
      class_thread_replies: { Args: { target_thread_id: string }; Returns: Json };
      class_thread_teacher_points: { Args: { target_thread_id: string }; Returns: Json };
      class_today: { Args: Record<PropertyKey, never>; Returns: string };
      class_waiting_members: { Args: { slug: string }; Returns: Json };
      class_week_totals: { Args: { class_id: string; week: string }; Returns: Json };
      class_winner_notice: { Args: { slug: string }; Returns: Json };
      class_winners_allowed: { Args: { grade: number }; Returns: boolean };
      classic_author_editable_fields: { Args: Record<PropertyKey, never>; Returns: string[] };
      classic_author_free_slug: {
        Args: { author_id: string; author_name: string; died: number };
        Returns: string;
      };
      classic_author_has_page: { Args: { target_author_id: string }; Returns: boolean };
      classic_author_merged: {
        Args: { into_author_id: string; merged_author_id: string };
        Returns: undefined;
      };
      classic_author_name_is_collection: { Args: { author_name: string }; Returns: boolean };
      classic_author_page: { Args: { author_slug: string }; Returns: Json };
      classic_author_page_minimum: { Args: Record<PropertyKey, never>; Returns: number };
      classic_author_shows_every_book: { Args: { target_author_id: string }; Returns: boolean };
      classic_author_slug_base: { Args: { author_name: string }; Returns: string };
      classic_author_slug_taken: {
        Args: { author_id: string; wanted_slug: string };
        Returns: boolean;
      };
      classic_author_source_links_ok: { Args: { links: Json }; Returns: boolean };
      classic_author_text_views_ok: { Args: { longest: number; views: Json }; Returns: boolean };
      classic_author_texts: {
        Args: { bio_views: Json; fun_fact_views: Json; hook_views: Json; lede_views: Json };
        Returns: Json;
      };
      classic_author_total_candidates: {
        Args: Record<PropertyKey, never>;
        Returns: {
          author_id: string;
          country_code: string;
          lowest_rating: Database['public']['Enums']['story_rating'];
          newest_work_at: string;
          shown_count: number;
        }[];
      };
      classic_authors_dying_in: { Args: { died: number }; Returns: Json };
      classic_book_is_whole_here: { Args: { target_story_id: string }; Returns: boolean };
      classic_cover_colour: { Args: { story_id: string }; Returns: string };
      classic_download: { Args: { story_slug: string }; Returns: Json };
      classic_download_is_checked: { Args: { target_story_id: string }; Returns: boolean };
      classic_download_rights_problem: {
        Args: { on_day?: string; target_story_id: string };
        Returns: string;
      };
      classic_download_source_id: { Args: { source_url: string }; Returns: string };
      classic_edition_details: {
        Args: { details: Json; edition_id: string; first_edition_id: string };
        Returns: Json;
      };
      classic_fix_is_small: {
        Args: { corrected_text: string; live_text: string };
        Returns: boolean;
      };
      classic_free_markets: {
        Args: {
          author_died_year: number;
          first_published_year: number;
          on_day: string;
          translator_died_year: number;
        };
        Returns: Json;
      };
      classic_import_row: { Args: { list_row: Json }; Returns: string };
      classic_kind_from_list: {
        Args: { list_type: string };
        Returns: Database['public']['Enums']['classic_kind'];
      };
      classic_source_title: { Args: { source_link: string }; Returns: string };
      classic_story_category: { Args: { details: Json }; Returns: string };
      classic_text_fingerprint: { Args: { target_story_id: string }; Returns: string };
      classic_text_stamp: { Args: { target_story_id: string }; Returns: string };
      classic_translator_download_problem: {
        Args: { confirmed: string[]; target_story_id: string; this_year: number };
        Returns: string;
      };
      classic_upsert_story: {
        Args: { details: Json; target_story_id: string; wanted_category_id: string };
        Returns: string;
      };
      classic_work_json: { Args: { target_story_id: string }; Returns: Json };
      classic_work_kind_group: { Args: { work_story_id: string }; Returns: string };
      classic_works_count: { Args: { shown_story_ids: string[] }; Returns: number };
      classic_writer_download_problem: {
        Args: { confirmed: string[]; target_story_id: string; this_year: number };
        Returns: string;
      };
      classics_account_id: { Args: Record<PropertyKey, never>; Returns: string };
      clean_bible_tags: { Args: { raw_tags: Json }; Returns: string[] };
      clean_certificate_code: { Args: { typed: string }; Returns: string };
      clean_country_codes: { Args: { codes: string[] }; Returns: string[] };
      clean_first_reader_words: {
        Args: { keeps_lines: boolean; longest: number; words: string };
        Returns: string;
      };
      clean_genre_slugs: { Args: { wanted: string[] }; Returns: string[] };
      clean_layout_fields: { Args: { fields: Json; layout: string }; Returns: Json };
      clean_mail_text: { Args: { longest: number; raw_text: string }; Returns: string };
      clean_member_detail: { Args: { detail_name: string; typed_value: string }; Returns: string };
      clean_mood_slugs: { Args: { wanted: string[] }; Returns: string[] };
      clean_reading_list_name: { Args: { typed_name: string }; Returns: string };
      clean_series_name: { Args: { wanted: string }; Returns: string };
      clear_abuse_image_record: { Args: { target_evidence_id: string }; Returns: boolean };
      clear_map_positions: { Args: { story_slug: string }; Returns: Json };
      clear_my_sign_in_failures: { Args: Record<PropertyKey, never>; Returns: undefined };
      close_account_first_readers: { Args: { target_user_id: string }; Returns: undefined };
      close_account_for_abuse_image: {
        Args: {
          account_message: string;
          found_case: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
          note_text: string;
        };
        Returns: boolean;
      };
      close_adult_work_of: { Args: { writer_id: string }; Returns: number };
      close_finished_safety_checks: { Args: { target_country: string }; Returns: undefined };
      close_known_ways_in: { Args: { target_user_id: string }; Returns: undefined };
      close_member_hint: { Args: { wanted_key: string }; Returns: undefined };
      close_parted_first_readers: { Args: { only_chapter_id?: string }; Returns: number };
      close_unused_account: { Args: { target_user_id: string }; Returns: undefined };
      close_unused_accounts: { Args: Record<PropertyKey, never>; Returns: Json };
      closed_market_age_outcome: {
        Args: {
          birth_month?: number;
          birth_year: number;
          country_code: string;
          region_code?: string;
        };
        Returns: string;
      };
      closed_market_age_outcome_for_age: {
        Args: { age: number; country_code: string; region_code?: string };
        Returns: string;
      };
      closest_search_word: { Args: { folded_word: string }; Returns: string };
      cms_band_problems: {
        Args: { band: Json; field_prefix: string; has_points: boolean };
        Returns: string[];
      };
      cms_content_problems: {
        Args: {
          version_row: Omit<
            Database['public']['Tables']['cms_versions']['Row'],
            Database['public']['Tables']['cms_versions']['ComputedFields']
          >;
        };
        Returns: string[];
      };
      cms_entry_problem: {
        Args: {
          wanted_key: string;
          wanted_kind: string;
          wanted_language: string;
          wanted_market: string;
        };
        Returns: string;
      };
      cms_fill_empty: { Args: { fallback: Json; wanted: Json }; Returns: Json };
      cms_guide_block_problems: { Args: { blocks: Json; place: string }; Returns: string[] };
      cms_guide_extra_problems: { Args: { body: Json }; Returns: string[] };
      cms_guide_kind_problems: { Args: { body: Json; content_kind: string }; Returns: string[] };
      cms_guide_list_problems: {
        Args: { fewest: number; items: Json; needed_words: string[]; place: string };
        Returns: string[];
      };
      cms_guide_missing_words: {
        Args: { english: Json; place: string; translation: Json };
        Returns: string[];
      };
      cms_guide_phrase_problems: {
        Args: { fewest: number; marks: Json; place: string; scene: string };
        Returns: string[];
      };
      cms_guide_picture_block_problems: { Args: { block: Json; place: string }; Returns: string[] };
      cms_guide_picture_problems: {
        Args: { alt_name: string; holder: Json; is_needed: boolean; place: string };
        Returns: string[];
      };
      cms_guide_problems: { Args: { body: Json }; Returns: string[] };
      cms_guide_scenes_problems: { Args: { block: Json; place: string }; Returns: string[] };
      cms_guide_steps_problems: { Args: { steps: Json }; Returns: string[] };
      cms_guide_text_list_problems: {
        Args: { is_needed: boolean; place: string; texts: Json };
        Returns: string[];
      };
      cms_guide_time_point_problems: {
        Args: { fewest: number; place: string; time_points: Json };
        Returns: string[];
      };
      cms_guide_translation_problems: {
        Args: { english: Json; translation: Json };
        Returns: string[];
      };
      cms_guide_word_problems: {
        Args: { item: Json; needed_words: string[]; place: string };
        Returns: string[];
      };
      cms_home_added_problems: { Args: { page: Json }; Returns: string[] };
      cms_home_page_problems: { Args: { page: Json }; Returns: string[] };
      cms_home_retired_problems: { Args: { page: Json }; Returns: string[] };
      cms_is_fully_translated: {
        Args: { english_page: Json; translation: Json };
        Returns: boolean;
      };
      cms_landing_lists_problems: { Args: { page: Json }; Returns: string[] };
      cms_landing_parts_problems: { Args: { parts: Json }; Returns: string[] };
      cms_link_problems: {
        Args: { field_name: string; markdown: string; market: string };
        Returns: string[];
      };
      cms_live_content_of: {
        Args: {
          version_row: Omit<
            Database['public']['Tables']['cms_versions']['Row'],
            Database['public']['Tables']['cms_versions']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      cms_live_versions: {
        Args: { wanted_kind: string };
        Returns: {
          content: NonNullable<Json>;
          content_kind: string;
          created_at: string;
          entry_key: string;
          id: string;
          is_removal: boolean;
          language_code: string | null;
          market_code: string | null;
          published_at: string | null;
          show_from: string | null;
          show_until: string | null;
          status: string;
          updated_at: string;
          user_id: string | null;
        }[];
        SetofOptions: {
          from: '*';
          to: 'cms_versions';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      cms_optional_group_problems: {
        Args: { field_names: string[]; field_values: string[]; longest: number[] };
        Returns: string[];
      };
      cms_search_problems: { Args: { search: Json }; Returns: string[] };
      cms_text_problem: {
        Args: { field_name: string; field_value: string; longest: number };
        Returns: string;
      };
      comment_audience_allows: {
        Args: {
          caller_id: string;
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      comment_is_shown_to_caller: {
        Args: {
          target: Omit<
            Database['public']['Tables']['comments']['Row'],
            Database['public']['Tables']['comments']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      comment_json: {
        Args: {
          story_writer_id: string;
          target: Omit<
            Database['public']['Tables']['comments']['Row'],
            Database['public']['Tables']['comments']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      comment_paragraph_json: {
        Args: {
          body: string;
          target: Omit<
            Database['public']['Tables']['comments']['Row'],
            Database['public']['Tables']['comments']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      comment_pause_after_changes: {
        Args: {
          changes: Json;
          current_row: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: string;
      };
      comment_pause_end: { Args: { pause_choice: string; starting_at?: string }; Returns: string };
      comment_pause_json: {
        Args: {
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      comment_quote_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['comments']['Row'],
            Database['public']['Tables']['comments']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      comment_reactions_json: { Args: { target_comment_id: string }; Returns: Json };
      comment_replies_json: { Args: { parent_id: string; story_writer_id: string }; Returns: Json };
      comment_state_for_caller: {
        Args: {
          target: Omit<
            Database['public']['Tables']['comments']['Row'],
            Database['public']['Tables']['comments']['ComputedFields']
          >;
        };
        Returns: string;
      };
      comment_wait_minutes: { Args: { author_id: string }; Returns: number };
      compliance_times_problem: { Args: { completed: string; received: string }; Returns: string };
      compute_daily_metrics: { Args: { for_day?: string }; Returns: number };
      compute_investor_metrics: { Args: { for_day: string }; Returns: number };
      compute_posting_metrics: { Args: { for_day: string }; Returns: number };
      compute_story_country_scores: { Args: Record<PropertyKey, never>; Returns: number };
      compute_story_pairs: { Args: Record<PropertyKey, never>; Returns: number };
      compute_story_scores: { Args: Record<PropertyKey, never>; Returns: number };
      confirm_historical_document: {
        Args: { locale: string; shown_text: string; text_version: string };
        Returns: undefined;
      };
      confirm_mature_content: { Args: Record<PropertyKey, never>; Returns: undefined };
      confirm_reminder_claim: { Args: { batch_size?: number; worker_key: string }; Returns: Json };
      confirm_reminder_is_due: { Args: { profile_id: string }; Returns: boolean };
      confirm_reminder_mark_sent: {
        Args: { profile_ids: string[]; worker_key: string };
        Returns: number;
      };
      confirm_teacher_email: { Args: { token: string }; Returns: Json };
      constant_writer_count: { Args: { last_day: string }; Returns: number };
      contact_topic_subject: { Args: { language: string; topic: string }; Returns: string };
      content_is_held_for_moderation: {
        Args: { item_id: string; item_type: Database['public']['Enums']['reportable_type'] };
        Returns: boolean;
      };
      contest_detail_problems: {
        Args: {
          target: Omit<
            Database['public']['Tables']['contests']['Row'],
            Database['public']['Tables']['contests']['ComputedFields']
          >;
        };
        Returns: string[];
      };
      contest_details_from_json: {
        Args: {
          current_row: Omit<
            Database['public']['Tables']['contests']['Row'],
            Database['public']['Tables']['contests']['ComputedFields']
          >;
          details: Json;
        };
        Returns: {
          age_groups: string[];
          created_at: string;
          entries_close_on: string | null;
          entries_open_on: string | null;
          id: string;
          judges: string;
          landing_page_id: string;
          language_codes: string[];
          market_codes: string[];
          name_en: string;
          name_ro: string;
          opened_at: string | null;
          prize_delivered_by: string;
          prize_en: string;
          prize_ro: string;
          results_on: string | null;
          results_published_at: string | null;
          rules_page_key: string | null;
          sponsor_name: string;
          updated_at: string;
          user_id: string | null;
          what_counts_en: string;
          what_counts_ro: string;
          word_limit: number | null;
        };
        SetofOptions: {
          from: '*';
          to: 'contests';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      contest_entries_have_closed: {
        Args: {
          target: Omit<
            Database['public']['Tables']['contests']['Row'],
            Database['public']['Tables']['contests']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      contest_entry_counts: {
        Args: {
          entry: Omit<
            Database['public']['Tables']['contest_entries']['Row'],
            Database['public']['Tables']['contest_entries']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      contest_entry_options: { Args: { story_slug: string }; Returns: Json };
      contest_landing_problems: {
        Args: {
          target: Omit<
            Database['public']['Tables']['contests']['Row'],
            Database['public']['Tables']['contests']['ComputedFields']
          >;
        };
        Returns: string[];
      };
      contest_problems: {
        Args: {
          target: Omit<
            Database['public']['Tables']['contests']['Row'],
            Database['public']['Tables']['contests']['ComputedFields']
          >;
        };
        Returns: string[];
      };
      contest_results_json: { Args: { content: Json; target_page_id: string }; Returns: Json };
      contest_rules_are_published: {
        Args: {
          target: Omit<
            Database['public']['Tables']['contests']['Row'],
            Database['public']['Tables']['contests']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      contest_story_problems: {
        Args: {
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
          target: Omit<
            Database['public']['Tables']['contests']['Row'],
            Database['public']['Tables']['contests']['ComputedFields']
          >;
        };
        Returns: string[];
      };
      contest_takes_entries_today: {
        Args: {
          target: Omit<
            Database['public']['Tables']['contests']['Row'],
            Database['public']['Tables']['contests']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      contest_writer_fits: {
        Args: {
          target: Omit<
            Database['public']['Tables']['contests']['Row'],
            Database['public']['Tables']['contests']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      contests_with_results: {
        Args: Record<PropertyKey, never>;
        Returns: {
          contest_id: string;
          entry_count: number;
          name_en: string;
          name_ro: string;
          page_slug: string;
          results_published_at: string;
          sponsor_name: string;
          winner_name: string;
        }[];
      };
      context_note_views_ok: { Args: { views: Json }; Returns: boolean };
      conversation_between: {
        Args: { first_user_id: string; second_user_id: string };
        Returns: {
          accepted_at: string | null;
          created_at: string;
          id: string;
          last_message_at: string;
          recipient_user_id: string;
          said_no_thanks_at: string | null;
          status: Database['public']['Enums']['conversation_status'];
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'conversations';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      conversation_can_send: {
        Args: {
          chat: Omit<
            Database['public']['Tables']['conversations']['Row'],
            Database['public']['Tables']['conversations']['ComputedFields']
          >;
          other_id: string;
          writer_id: string;
        };
        Returns: boolean;
      };
      conversation_messages_json: { Args: { chat_id: string; reader_id: string }; Returns: Json };
      conversation_with: { Args: { other_handle: string }; Returns: Json };
      cookbook_genre_counts: { Args: { language?: string }; Returns: Json };
      cookbook_print: { Args: { story_slug: string }; Returns: Json };
      copy_moderation: { Args: { new_item_id: string; old_item_id: string }; Returns: undefined };
      corrected_search_word: { Args: { typed_word: string }; Returns: string };
      count_about_page_numbers: { Args: Record<PropertyKey, never>; Returns: undefined };
      count_classic_downloads: {
        Args: Record<PropertyKey, never>;
        Returns: {
          answer: string;
          books: number;
          source_host: string;
        }[];
      };
      count_links: { Args: { body: string }; Returns: number };
      count_missing_daily_metrics: { Args: Record<PropertyKey, never>; Returns: number };
      count_platform_sizes: { Args: Record<PropertyKey, never>; Returns: number };
      count_platform_totals: { Args: Record<PropertyKey, never>; Returns: number };
      count_search: {
        Args: { result_size: string; used_correction: boolean; used_filters: boolean };
        Returns: undefined;
      };
      count_words: { Args: { body: string }; Returns: number };
      counted_member_works: {
        Args: Record<PropertyKey, never>;
        Returns: {
          published_on: string;
          story_id: string;
        }[];
      };
      counted_members: {
        Args: Record<PropertyKey, never>;
        Returns: {
          joined_on: string;
          member_id: string;
        }[];
      };
      country_asks_for_age_check: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      country_has_ranking: { Args: { country: string }; Returns: boolean };
      country_settles_story: {
        Args: { hidden_in_countries: string[]; writer_id: string };
        Returns: boolean;
      };
      counts_for_metrics: { Args: { person_id: string }; Returns: boolean };
      cover_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      create_bible_entry: { Args: { entry_title: string; section_id: string }; Returns: Json };
      create_chapter: { Args: { story_slug: string }; Returns: Json };
      create_class_space: {
        Args: {
          banner?: Database['public']['Enums']['space_banner'];
          description: string;
          grade?: number;
          name: string;
          rules?: string;
          school?: string;
        };
        Returns: Json;
      };
      create_monthly_safety_checks: { Args: Record<PropertyKey, never>; Returns: number };
      create_my_support_ticket: {
        Args: {
          body: string;
          category?: Database['public']['Enums']['support_ticket_category'];
          subject: string;
        };
        Returns: Json;
      };
      create_profile_from_sign_up: {
        Args: { new_user_id: string; sign_up_data: Json };
        Returns: undefined;
      };
      create_reading_list: { Args: { list_name: string }; Returns: Json };
      create_series: { Args: { series_name: string; story_ids: string[] }; Returns: string };
      create_space: {
        Args: {
          banner?: Database['public']['Enums']['space_banner'];
          description: string;
          icon?: string;
          joining?: Database['public']['Enums']['space_joining'];
          name: string;
          posting?: Database['public']['Enums']['space_posting'];
          readers?: Database['public']['Enums']['space_readers'];
          rules?: string;
        };
        Returns: Json;
      };
      create_story: {
        Args: {
          blurb: string;
          category_slug: string;
          cover: Json;
          labels?: Json;
          language_code: string;
          story_id?: string;
          tag_names: string[];
          title: string;
        };
        Returns: Json;
      };
      create_story_character: {
        Args: { character_name: string; character_role: string; story_slug: string };
        Returns: Json;
      };
      current_member_detail: {
        Args: {
          detail_name: string;
          profile_row: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: string;
      };
      custom_role_area_in_reach: {
        Args: { wanted_access: string; wanted_area: string };
        Returns: boolean;
      };
      custom_role_area_problem: { Args: { new_areas: Json }; Returns: string };
      custom_role_areas_json: { Args: { target_role_id: string }; Returns: Json };
      custom_role_assignable_areas: {
        Args: Record<PropertyKey, never>;
        Returns: {
          area: string;
        }[];
      };
      custom_role_in_reach: { Args: { target_role_id: string }; Returns: boolean };
      data_export_held_tables: {
        Args: Record<PropertyKey, never>;
        Returns: {
          is_included: boolean;
          table_name: string;
          why_left_out: string;
        }[];
      };
      data_export_of: { Args: { owner_id: string }; Returns: Json };
      data_export_tables: {
        Args: Record<PropertyKey, never>;
        Returns: {
          is_included: boolean;
          table_name: string;
          why_left_out: string;
        }[];
      };
      data_request_by_parent_token: {
        Args: { raw_token: string };
        Returns: {
          channel: Database['public']['Enums']['data_request_channel'];
          closed_at: string | null;
          copies_sent: NonNullable<Json>;
          created_at: string;
          created_by_user_id: string;
          due_on: string;
          extended_at: string | null;
          extended_to: string | null;
          extension_reason: string | null;
          goes_to_parent: boolean;
          handled_by_user_id: string;
          id: string;
          identity: Database['public']['Enums']['data_request_identity'];
          identity_answered_at: string | null;
          identity_asked_at: string | null;
          note: string;
          outcome: string | null;
          parent_check_token_hash: string | null;
          parent_copy_opened_at: string | null;
          parent_copy_sent_at: string | null;
          parent_copy_token_hash: string | null;
          received_on: string;
          reference: string;
          request_type: Database['public']['Enums']['data_request_type'];
          state: Database['public']['Enums']['data_request_state'];
          support_ticket_id: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'data_requests';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      data_request_deadline: {
        Args: {
          request: Omit<
            Database['public']['Tables']['data_requests']['Row'],
            Database['public']['Tables']['data_requests']['ComputedFields']
          >;
        };
        Returns: string;
      };
      data_request_files_json: {
        Args: { target_request_id: string; with_file_name: boolean };
        Returns: Json;
      };
      data_request_json: {
        Args: {
          request: Omit<
            Database['public']['Tables']['data_requests']['Row'],
            Database['public']['Tables']['data_requests']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      data_request_parent_consent: {
        Args: { person_id: string };
        Returns: {
          created_at: string;
          decided_at: string | null;
          id: string;
          is_guardian_confirmed: boolean;
          language: string;
          parent_email: string;
          privacy_version_id: string | null;
          spotlight_agreed_at: string | null;
          spotlight_requested_at: string | null;
          spotlight_token_hash: string | null;
          spotlight_withdrawn_at: string | null;
          status: string;
          terms_version_id: string | null;
          token_hash: string;
          updated_at: string;
          user_id: string;
          withdrawn_at: string | null;
          withdrawn_by: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'parental_consents';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      data_request_parent_copy_state: {
        Args: {
          request: Omit<
            Database['public']['Tables']['data_requests']['Row'],
            Database['public']['Tables']['data_requests']['ComputedFields']
          >;
        };
        Returns: string;
      };
      data_request_parent_email: {
        Args: {
          consent: Omit<
            Database['public']['Tables']['parental_consents']['Row'],
            Database['public']['Tables']['parental_consents']['ComputedFields']
          >;
          request: Omit<
            Database['public']['Tables']['data_requests']['Row'],
            Database['public']['Tables']['data_requests']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      data_request_parent_is_signed: {
        Args: { purpose: string; signature: string; target_request_id: string; token_hash: string };
        Returns: boolean;
      };
      data_request_parent_link: { Args: { token: string }; Returns: Json };
      data_request_person_is_under_16: { Args: { person_id: string }; Returns: boolean };
      data_request_urgency: {
        Args: {
          request: Omit<
            Database['public']['Tables']['data_requests']['Row'],
            Database['public']['Tables']['data_requests']['ComputedFields']
          >;
        };
        Returns: string;
      };
      day_totals_for_investors: {
        Args: { for_day: string };
        Returns: {
          metric: string;
          value: number;
        }[];
      };
      decide_case: {
        Args: {
          chosen_action: Database['public']['Enums']['moderation_action'];
          message_to_person: string;
          note_text: string;
          send_statement: boolean;
          suspension_days: number;
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      decide_space_join_request: {
        Args: { approve: boolean; handle: string; slug: string };
        Returns: Json;
      };
      decider_of_statement: {
        Args: {
          target: Omit<
            Database['public']['Tables']['statements_of_reasons']['Row'],
            Database['public']['Tables']['statements_of_reasons']['ComputedFields']
          >;
        };
        Returns: string;
      };
      decline_guardian_age_proof: { Args: { token: string }; Returns: Json };
      default_email_delivery: {
        Args: { kind: Database['public']['Enums']['notification_kind'] };
        Returns: Database['public']['Enums']['email_delivery'];
      };
      delete_account_conversation: { Args: { target_user_id: string }; Returns: undefined };
      delete_account_data: { Args: { target_user_id: string }; Returns: undefined };
      delete_account_first_readers: { Args: { target_user_id: string }; Returns: undefined };
      delete_account_forum_posts: { Args: { target_user_id: string }; Returns: undefined };
      delete_account_rows: { Args: { target_user_id: string }; Returns: undefined };
      delete_account_stories: { Args: { target_user_id: string }; Returns: undefined };
      delete_banned_account_content: { Args: { target_user_id: string }; Returns: undefined };
      delete_banned_accounts: { Args: Record<PropertyKey, never>; Returns: number };
      delete_bible_entry: { Args: { entry_id: string }; Returns: Json };
      delete_bible_section: { Args: { section_id: string }; Returns: Json };
      delete_chapter: { Args: { chapter_code: string }; Returns: Json };
      delete_chapter_scene: { Args: { scene_id: string }; Returns: Json };
      delete_character_relationship: { Args: { relationship_id: string }; Returns: Json };
      delete_class_competition: { Args: { target_competition_id: string }; Returns: Json };
      delete_comment: { Args: { comment_id: string }; Returns: boolean };
      delete_conversation: { Args: { other_handle: string }; Returns: Json };
      delete_criteria_template: { Args: { target_template_id: string }; Returns: Json };
      delete_ended_ban_records: { Args: Record<PropertyKey, never>; Returns: number };
      delete_first_reader_answer: { Args: { answer_id: string }; Returns: undefined };
      delete_forum_post: { Args: { post_id: string }; Returns: Json };
      delete_marketing_detail: { Args: { detail_id: string; story_slug: string }; Returns: Json };
      delete_moderation_case: { Args: { target_case_id: string }; Returns: undefined };
      delete_my_account_now: { Args: Record<PropertyKey, never>; Returns: Json };
      delete_my_story: { Args: { story_slug: string }; Returns: Json };
      delete_my_team_message: { Args: { target_notification_id: string }; Returns: undefined };
      delete_phone_address: { Args: { phone_address?: string }; Returns: boolean };
      delete_plan_act: { Args: { act_id: string; story_slug: string }; Returns: Json };
      delete_reading_list: { Args: { list_id: string }; Returns: Json };
      delete_removed_pictures: { Args: { ending_case_id: string }; Returns: number };
      delete_series: { Args: { series_slug: string }; Returns: undefined };
      delete_story_character: { Args: { character_id: string }; Returns: Json };
      delete_story_event: { Args: { event_id: string }; Returns: Json };
      delete_story_idea: { Args: { idea_id: string }; Returns: Json };
      discard_kept_sketch: { Args: Record<PropertyKey, never>; Returns: boolean };
      disconnect_canva: { Args: Record<PropertyKey, never>; Returns: boolean };
      dismiss_class_winner_notice: { Args: { target_competition_id: string }; Returns: boolean };
      dismiss_space_welcome: { Args: { slug: string }; Returns: undefined };
      display_name: { Args: { handle: string; pen_name: string }; Returns: string };
      downvote_comment: {
        Args: { comment_id: string; should_downvote: boolean };
        Returns: boolean;
      };
      drop_old_sign_up_ip_tokens: { Args: Record<PropertyKey, never>; Returns: number };
      drop_waiting_proof_files: { Args: { check_id: string }; Returns: undefined };
      edit_forum_post: { Args: { body: string; post_id: string; title?: string }; Returns: Json };
      edition_chapter_code: {
        Args: { edition_id: string; first_edition_id: string; source_chapter_id: string };
        Returns: string;
      };
      edition_is_original: {
        Args: {
          edition: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      edition_is_readable: {
        Args: {
          edition: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      edition_page_chapters: {
        Args: { edition_id: string; first_edition_id: string };
        Returns: Json;
      };
      email_delivery_for: {
        Args: { kind: Database['public']['Enums']['notification_kind']; target_user_id: string };
        Returns: string;
      };
      email_domain_allowed: { Args: { email: string }; Returns: boolean };
      email_worker_act_as: {
        Args: { saved_claims?: string; target_user_id: string };
        Returns: undefined;
      };
      email_worker_claim: { Args: { batch_size?: number; worker_key: string }; Returns: Json };
      email_worker_items: {
        Args: {
          queued: Omit<
            Database['public']['Tables']['email_outbox']['Row'],
            Database['public']['Tables']['email_outbox']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      email_worker_key_matches: { Args: { worker_key: string }; Returns: boolean };
      email_worker_mark_sent: {
        Args: { outbox_ids: string[]; worker_key: string };
        Returns: number;
      };
      email_worker_unsubscribe_key: { Args: { target_user_id: string }; Returns: string };
      embed_json: {
        Args: {
          card: Omit<
            Database['public']['Tables']['chapter_embeds']['Row'],
            Database['public']['Tables']['chapter_embeds']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      end_ban_hold: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      end_class_competition: { Args: { target_competition_id: string }; Returns: Json };
      end_class_invite: { Args: { slug: string }; Returns: boolean };
      end_comment_pauses: { Args: Record<PropertyKey, never>; Returns: number };
      end_first_reader_share: { Args: { target_chapter_id: string }; Returns: undefined };
      end_live_class_invites: { Args: { target_space_id: string }; Returns: number };
      end_my_comment_pause: { Args: { story_slug: string }; Returns: Json };
      end_my_session: { Args: { target_session_id: string }; Returns: boolean };
      end_offer_in_support_answer: { Args: { at_moment?: string }; Returns: number };
      ends_with_staff_suffix: { Args: { candidate: string }; Returns: boolean };
      english_spelling_pairs: {
        Args: Record<PropertyKey, never>;
        Returns: {
          american: string;
          british: string;
        }[];
      };
      english_spellings: { Args: { folded_text: string }; Returns: string[] };
      enter_contest: {
        Args: { story_slug: string; target_contest_id: string };
        Returns: undefined;
      };
      erase_closed_account: { Args: { target_user_id: string }; Returns: undefined };
      erase_unchecked_account: { Args: { target_user_id: string }; Returns: undefined };
      erase_unchecked_accounts: { Args: Record<PropertyKey, never>; Returns: number };
      escalate_on_call_alerts: { Args: Record<PropertyKey, never>; Returns: number };
      expect_identity_link: { Args: { wanted_provider: string }; Returns: undefined };
      export_account_of: { Args: { owner_id: string }; Returns: Json };
      export_download_allowed: { Args: { object_name: string }; Returns: boolean };
      export_file_extension: {
        Args: {
          choices: boolean[];
          document_format: string;
          kind: Database['public']['Enums']['export_kind'];
          story_id: string;
        };
        Returns: string;
      };
      export_first_reader_answers_of: { Args: { owner_id: string }; Returns: Json };
      export_first_readers_of: { Args: { owner_id: string }; Returns: Json };
      export_held_about_of: { Args: { owner_id: string }; Returns: Json };
      export_library_of: { Args: { owner_id: string }; Returns: Json };
      export_parent_link_open_allowed: { Args: { object_name: string }; Returns: boolean };
      export_pictures_of: { Args: { owner_id: string }; Returns: Json };
      export_row_for_owner: { Args: { stored_row: Json }; Returns: Json };
      export_rows_without: {
        Args: {
          chapter_ids: string[];
          item_ids: string[];
          story_ids: string[];
          table_name: string;
          table_rows: Json;
        };
        Returns: Json;
      };
      export_staff_open_allowed: { Args: { object_name: string }; Returns: boolean };
      export_staff_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      export_stories_as_before_closing: {
        Args: { closed_at: string; tables: Json };
        Returns: Json;
      };
      export_support_tickets_of: { Args: { owner_id: string }; Returns: Json };
      export_tables_of: { Args: { owner_id: string }; Returns: Json };
      export_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      export_without_left_out: { Args: { document: Json; target_user_id: string }; Returns: Json };
      export_without_team_messages: { Args: { tables: Json }; Returns: Json };
      face_age_check_result: {
        Args: {
          adult_face_age: number;
          country_minimum: number;
          date_age: number;
          face_age: number;
          margin: number;
        };
        Returns: Database['public']['Enums']['age_check_result'];
      };
      face_check_minimum_age: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: number;
      };
      featured_candidate_rows: {
        Args: Record<PropertyKey, never>;
        Returns: {
          category_slug: string;
          first_published_at: string;
          followers: number;
          ineligible_reason: string;
          is_new_writer: boolean;
          rank: number;
          rank_change: number;
          rating: Database['public']['Enums']['story_rating'];
          read_through: number;
          reads_7d: number;
          score: number;
          slug: string;
          story_id: string;
          title: string;
          writer_handle: string;
          writer_pen_name: string;
        }[];
      };
      featured_ineligible_reason: { Args: { target_story_id: string }; Returns: string };
      featured_stories_now: { Args: Record<PropertyKey, never>; Returns: Json };
      few_as_words: { Args: { total: number }; Returns: Json };
      fill_ad_slot: {
        Args: {
          context: Json;
          slot_format: Database['public']['Enums']['ad_format'];
          used_keys: string[];
          wanted_page_key: string;
          wanted_slot_key: string;
        };
        Returns: Json;
      };
      fill_classic_author_details: {
        Args: { author_name: string; details: Json };
        Returns: string;
      };
      finish_account_deletion: { Args: { target_deletion_id: string }; Returns: undefined };
      finish_data_export: { Args: { export_id: string; story_count: number }; Returns: Json };
      finish_onboarding: { Args: Record<PropertyKey, never>; Returns: undefined };
      finish_rules_walkthrough: { Args: Record<PropertyKey, never>; Returns: undefined };
      finish_social_sign_up: { Args: { sign_up_data: Json }; Returns: Json };
      finish_staff_sign_in: { Args: Record<PropertyKey, never>; Returns: string };
      finishes_story: {
        Args: {
          read_percent: number;
          target_chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      first_chapter_passage: {
        Args: { skip_slug?: string; wanted_language?: string };
        Returns: Json;
      };
      first_other_book: {
        Args: {
          item_id: string;
          item_kind: string;
          leaving_story_id: string;
          target_series_id: string;
        };
        Returns: string;
      };
      first_outside_comment_at: {
        Args: { target_chapter: string; writer_id: string };
        Returns: string;
      };
      first_reader_access: {
        Args: {
          target: Omit<
            Database['public']['Tables']['first_readers']['Row'],
            Database['public']['Tables']['first_readers']['ComputedFields']
          >;
        };
        Returns: string;
      };
      first_reader_answer_content: { Args: { answer_id: string }; Returns: Json };
      first_reader_answer_gone_at: {
        Args: {
          answer: Omit<
            Database['public']['Tables']['first_reader_answers']['Row'],
            Database['public']['Tables']['first_reader_answers']['ComputedFields']
          >;
        };
        Returns: string;
      };
      first_reader_answer_state: {
        Args: {
          answer: Omit<
            Database['public']['Tables']['first_reader_answers']['Row'],
            Database['public']['Tables']['first_reader_answers']['ComputedFields']
          >;
        };
        Returns: string;
      };
      first_reader_answers_are_held: { Args: { answers_id: string }; Returns: boolean };
      first_reader_answers_received: { Args: { answers_id: string }; Returns: Json };
      first_reader_candidate: {
        Args: { target_chapter_id: string; wanted_handle: string };
        Returns: {
          adults_may_message: boolean;
          age_check_method: Database['public']['Enums']['age_check_method'] | null;
          age_check_result: Database['public']['Enums']['age_check_result'];
          age_checked_at: string | null;
          age_country_email_due_at: string | null;
          age_email_claimed_at: string | null;
          age_warning_sent_at: string | null;
          age_warning_sent_for: string | null;
          appearance_saved_at: string | null;
          avatar_picture_id: string | null;
          avatar_recipe: Json | null;
          bio: string;
          birth_date: string | null;
          birth_month: number | null;
          birth_year: number | null;
          birthday_month: number | null;
          checks_personal_details: boolean | null;
          colour_mode: string;
          confirm_reminder_attempts: number;
          confirm_reminder_claimed_at: string | null;
          confirm_reminder_sent_at: string | null;
          consent_grace_until: string | null;
          country_chosen_at: string | null;
          country_code: string | null;
          created_at: string;
          deleted_at: string | null;
          founding_member_since: string | null;
          handle: string | null;
          handle_changed_at: string | null;
          handle_skeleton: string | null;
          handle_slug: string | null;
          headline: string;
          high_contrast: boolean;
          highest_rank_notified: Database['public']['Enums']['writer_rank'] | null;
          id: string;
          initials_colour: string;
          is_staff_account: boolean;
          last_active_at: string | null;
          legal_region_code: string;
          less_motion: boolean;
          library_visible_to: Database['public']['Enums']['library_audience'];
          locale: string;
          look: string;
          marketing_email_opt_in: boolean;
          mature_content_ok_at: string | null;
          message_emails_on: boolean | null;
          message_quiet_from: string | null;
          message_quiet_hours_on: boolean | null;
          message_quiet_until: string | null;
          messages_from: Database['public']['Enums']['message_audience'] | null;
          onboarded_at: string | null;
          pen_name: string | null;
          pen_name_changed_at: string | null;
          pro_reason: string | null;
          pro_until: string | null;
          profile_visible_to: Database['public']['Enums']['profile_audience'] | null;
          reading_languages: string[] | null;
          region_code: string | null;
          rules_walkthrough_seen_at: string | null;
          shows_in_writing_now: boolean | null;
          shows_online_status: boolean;
          shows_reader_level: boolean;
          shows_stories_in_search: boolean | null;
          signature: string | null;
          signature_picture_id: string | null;
          suggest_me: boolean | null;
          suggests_from_reading: boolean | null;
          teacher_badge_since: string | null;
          time_zone: string | null;
          updated_at: string;
          website_url: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'profiles';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      first_reader_chapter: {
        Args: { chapter_code: string };
        Returns: {
          code: string;
          created_at: string;
          deleted_at: string | null;
          draft_body: string;
          draft_layout_fields: Json | null;
          draft_saved_at: string | null;
          draft_title: string;
          draft_version: number;
          edited_at: string | null;
          first_published_at: string | null;
          id: string;
          is_last: boolean;
          is_poem: boolean;
          kind: string;
          last_published_at: string | null;
          layout: string;
          own_rating: Database['public']['Enums']['story_rating'] | null;
          poem_alignment: string;
          position: number;
          published_body: string | null;
          published_layout_fields: Json | null;
          published_title: string | null;
          published_word_count: number | null;
          scheduled_for: string | null;
          show_line_numbers: boolean;
          status: Database['public']['Enums']['chapter_status'];
          story_id: string;
          tell_followers: boolean;
          translation_of_chapter_id: string | null;
          unpublished_at: string | null;
          updated_at: string;
          user_id: string;
          word_count: number;
        };
        SetofOptions: {
          from: '*';
          to: 'chapters';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      first_reader_chapter_place: {
        Args: {
          chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      first_reader_copy_json: {
        Args: {
          copy: Omit<
            Database['public']['Tables']['first_reader_copies']['Row'],
            Database['public']['Tables']['first_reader_copies']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      first_reader_draft: {
        Args: {
          target: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
        };
        Returns: {
          body: string;
          chapter_title: string;
          language_code: string;
          layout: string;
          pictures_left_out: boolean;
          poem_alignment: string;
          rating: Database['public']['Enums']['story_rating'];
          show_line_numbers: boolean;
          story_title: string;
        }[];
      };
      first_reader_item: { Args: { item_id: string }; Returns: Json };
      first_reader_may_report_copy: {
        Args: {
          copy: Omit<
            Database['public']['Tables']['first_reader_copies']['Row'],
            Database['public']['Tables']['first_reader_copies']['ComputedFields']
          >;
          reader_id: string;
        };
        Returns: boolean;
      };
      first_reader_note_is_shown: {
        Args: {
          target: Omit<
            Database['public']['Tables']['notifications']['Row'],
            Database['public']['Tables']['notifications']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      first_reader_note_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['notifications']['Row'],
            Database['public']['Tables']['notifications']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      first_reader_own_answers: { Args: { reader_row_id: string }; Returns: Json };
      first_reader_people: { Args: { target_chapter_id: string }; Returns: Json };
      first_reader_person: { Args: { chapter_code: string; wanted_handle: string }; Returns: Json };
      first_reader_published_chapter: { Args: { target_chapter_id: string }; Returns: Json };
      first_reader_report_time: { Args: Record<PropertyKey, never>; Returns: string };
      first_reader_share_problem: {
        Args: {
          target: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
        };
        Returns: string;
      };
      first_reader_suggestions: {
        Args: {
          target: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      first_reader_text: { Args: { draft_body: string }; Returns: string };
      first_readers_are_apart: { Args: { reader_id: string; writer_id: string }; Returns: boolean };
      first_readers_page: { Args: { chapter_code: string }; Returns: Json };
      flag_class_point_pairs: { Args: { run_at?: string }; Returns: number };
      flag_possible_returning_user: { Args: { new_user_id: string }; Returns: string };
      fold_look_alike_characters: { Args: { name: string }; Returns: string };
      fold_old_daily_totals: { Args: Record<PropertyKey, never>; Returns: number };
      follow_forum_thread: { Args: { thread_number: number; wanted: boolean }; Returns: boolean };
      follow_series: { Args: { series_slug: string; should_follow: boolean }; Returns: Json };
      follow_story: { Args: { should_follow: boolean; story_slug: string }; Returns: Json };
      follow_writer: { Args: { should_follow: boolean; target_handle: string }; Returns: Json };
      follower_count_of: { Args: { writer_id: string }; Returns: number };
      forget_character_picture: { Args: { old_picture_id: string }; Returns: Json };
      forget_old_activity: { Args: Record<PropertyKey, never>; Returns: number };
      forum_and_children: { Args: { top_forum_id: string }; Returns: string[] };
      forum_answer_post: {
        Args: {
          target: Omit<
            Database['public']['Tables']['forum_threads']['Row'],
            Database['public']['Tables']['forum_threads']['ComputedFields']
          >;
        };
        Returns: {
          body: string;
          created_at: string;
          deleted_at: string | null;
          edited_at: string | null;
          id: string;
          moved_from_thread_id: string | null;
          post_number: number;
          quoted_post_ids: string[];
          thread_id: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: 'forum_threads';
          to: 'forum_posts';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      forum_as_json: { Args: { target_forum_id: string }; Returns: Json };
      forum_first_unread_post: {
        Args: {
          target: Omit<
            Database['public']['Tables']['forum_threads']['Row'],
            Database['public']['Tables']['forum_threads']['ComputedFields']
          >;
        };
        Returns: number;
      };
      forum_has_unread: { Args: { target_forum_id: string }; Returns: boolean };
      forum_index: {
        Args: { language_code: string };
        Returns: {
          accent: Database['public']['Enums']['forum_accent'];
          description: string;
          has_unread: boolean;
          icon: string;
          id: string;
          is_pinned: boolean;
          latest_activity_at: string;
          latest_post: Json;
          level: number;
          name: string;
          parent_id: string;
          position: number;
          post_count: number;
          slug: string;
          thread_count: number;
        }[];
      };
      forum_live_post_count: { Args: { target_thread_id: string }; Returns: number };
      forum_name_in: {
        Args: { target_forum_id: string; wanted_language: string };
        Returns: {
          description: string;
          name: string;
        }[];
      };
      forum_name_problems: { Args: { names: Json }; Returns: string[] };
      forum_new_for_you: { Args: { how_many?: number; language_code?: string }; Returns: Json };
      forum_new_thread_counts: { Args: Record<PropertyKey, never>; Returns: Json };
      forum_newest_threads: {
        Args: { how_many?: number; language_code: string };
        Returns: {
          created_at: string;
          forum_name: string;
          forum_slug: string;
          reply_count: number;
          thread_number: number;
          title: string;
          writer_name: string;
        }[];
      };
      forum_person_json: { Args: { person_id: string }; Returns: Json };
      forum_post_history: { Args: { post_id: string }; Returns: Json };
      forum_post_is_space_hidden: {
        Args: {
          target: Omit<
            Database['public']['Tables']['forum_posts']['Row'],
            Database['public']['Tables']['forum_posts']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      forum_post_json: {
        Args: {
          starter_id: string;
          target: Omit<
            Database['public']['Tables']['forum_posts']['Row'],
            Database['public']['Tables']['forum_posts']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      forum_post_search_text: {
        Args: {
          target: Omit<
            Database['public']['Tables']['forum_posts']['Row'],
            Database['public']['Tables']['forum_posts']['ComputedFields']
          >;
          thread_title: string;
        };
        Returns: string;
      };
      forum_post_state_for_caller: {
        Args: {
          target: Omit<
            Database['public']['Tables']['forum_posts']['Row'],
            Database['public']['Tables']['forum_posts']['ComputedFields']
          >;
        };
        Returns: string;
      };
      forum_post_vote_target: {
        Args: { post_id: string };
        Returns: {
          body: string;
          created_at: string;
          deleted_at: string | null;
          edited_at: string | null;
          id: string;
          moved_from_thread_id: string | null;
          post_number: number;
          quoted_post_ids: string[];
          thread_id: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'forum_posts';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      forum_post_votes_json: {
        Args: {
          can_vote: boolean;
          target: Omit<
            Database['public']['Tables']['forum_posts']['Row'],
            Database['public']['Tables']['forum_posts']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      forum_post_wait_minutes: { Args: { author_id: string }; Returns: number };
      forum_post_word_count: { Args: { post_text: string }; Returns: number };
      forum_posting_rules: { Args: { forum_slug: string; language_code: string }; Returns: Json };
      forum_quote_json: { Args: { quoted_post_id: string }; Returns: Json };
      forum_quotes_for_reply: {
        Args: { target_thread_id: string; wanted: string[] };
        Returns: string[];
      };
      forum_read_since: { Args: { target_forum_id: string }; Returns: string };
      forum_search_snippet: { Args: { body: string }; Returns: string };
      forum_thread: {
        Args: { after_post?: number; thread_number: number; up_to_post?: number };
        Returns: Json;
      };
      forum_thread_for_moderation: {
        Args: { reason: string; thread_number: number };
        Returns: {
          answer_post_id: string | null;
          bumped_at: string;
          continues_in_thread_id: string | null;
          created_at: string;
          deleted_at: string | null;
          due_at: string | null;
          forum_id: string;
          id: string;
          is_sticky: boolean;
          last_post_at: string;
          last_post_number: number;
          lock_reason: string | null;
          locked_at: string | null;
          locked_by_user_id: string | null;
          thread_number: number;
          title: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'forum_threads';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      forum_thread_header_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['forum_threads']['Row'],
            Database['public']['Tables']['forum_threads']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      forum_thread_is_shown: {
        Args: {
          target: Omit<
            Database['public']['Tables']['forum_threads']['Row'],
            Database['public']['Tables']['forum_threads']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      forum_thread_list: {
        Args: { forum_slug: string; older_than?: string; skip?: number; sort?: string };
        Returns: Json;
      };
      forum_thread_pointer_json: { Args: { pointed_thread_id: string }; Returns: Json };
      forum_thread_summary_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['forum_threads']['Row'],
            Database['public']['Tables']['forum_threads']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      forum_unread_post_count: {
        Args: {
          target: Omit<
            Database['public']['Tables']['forum_threads']['Row'],
            Database['public']['Tables']['forum_threads']['ComputedFields']
          >;
        };
        Returns: number;
      };
      free_limit: { Args: { limit_name: string }; Returns: number };
      free_limit_reached: { Args: { current_count: number; limit_name: string }; Returns: boolean };
      free_pro_end: { Args: { end_from_joining: string; reason: string }; Returns: string };
      free_story_slug: { Args: { wanted_slug: string }; Returns: string };
      game_passage: { Args: { skip_slug?: string; wanted_language?: string }; Returns: Json };
      generate_invite_code: { Args: Record<PropertyKey, never>; Returns: string };
      genre_name_in: {
        Args: {
          genre: Omit<
            Database['public']['Tables']['genres']['Row'],
            Database['public']['Tables']['genres']['ComputedFields']
          >;
          wanted_language: string;
        };
        Returns: string;
      };
      get_chapter: { Args: { chapter_code: string; story_slug: string }; Returns: Json };
      get_link_preview: { Args: { chapter_code?: string; story_slug: string }; Returns: Json };
      get_public_story_plan: { Args: { story_slug: string }; Returns: Json };
      get_shared_passage: {
        Args: { chapter_code: string; first_block: number; last_block: number; story_slug: string };
        Returns: Json;
      };
      get_shared_picture: {
        Args: { block_number: number; chapter_code: string; story_slug: string };
        Returns: Json;
      };
      get_story_page: { Args: { story_slug: string }; Returns: Json };
      get_writer_profile: { Args: { wanted_handle: string }; Returns: Json };
      give_class_points: {
        Args: { new_note?: string; new_points: number; target_chapter_id: string };
        Returns: Json;
      };
      grant_sign_up_pro: { Args: { new_user_id: string }; Returns: undefined };
      grant_teacher_badge: { Args: { target_user_id: string }; Returns: undefined };
      greeting_for: {
        Args: { birthday_month: number; greeting_day: string; joined_at: string };
        Returns: string;
      };
      growth_days: {
        Args: Record<PropertyKey, never>;
        Returns: {
          measure: string;
          on_day: string;
          total: number;
        }[];
      };
      growth_members_by_country: { Args: Record<PropertyKey, never>; Returns: Json };
      growth_points: { Args: { first_day: string; step: string }; Returns: Json };
      guardian_age_proof_request: { Args: { token: string }; Returns: Json };
      guardian_link_by_token: {
        Args: { raw_token: string };
        Returns: {
          answered_at: string | null;
          created_at: string;
          expires_at: string;
          guardian_email: string;
          id: string;
          issued_names: string[];
          language: string;
          manual_age_check_id: string;
          status: string;
          token_hash: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'age_proof_guardian_links';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      guardian_link_state: {
        Args: {
          link: Omit<
            Database['public']['Tables']['age_proof_guardian_links']['Row'],
            Database['public']['Tables']['age_proof_guardian_links']['ComputedFields']
          >;
        };
        Returns: string;
      };
      guess_game_chapter_fits: {
        Args: {
          target: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      guess_game_is_under_review: {
        Args: { item_kind: Database['public']['Enums']['reportable_type']; target_id: string };
        Returns: boolean;
      };
      guess_game_paragraphs: {
        Args: {
          chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: {
          paragraph_key: string;
          passage: string;
          place: number;
        }[];
      };
      guess_game_picks_now: {
        Args: {
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: {
          agreed_at: string;
          chapter_code: string;
          chapter_id: string;
          chapter_position: number;
          chapter_title: string;
          paragraph_key: string;
          passage: string;
          place: number;
        }[];
      };
      guess_game_story_fits: {
        Args: {
          target: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      guess_game_writer_fits: { Args: { person_id: string }; Returns: boolean };
      guide_by_address: {
        Args: { guide_address: string; visitor_country?: string; wanted_language?: string };
        Returns: {
          content: Json;
          entry_key: string;
          language_code: string;
          market_code: string;
          show_from: string;
          show_until: string;
        }[];
      };
      guide_cards: {
        Args: { visitor_country?: string; wanted_language?: string };
        Returns: {
          content: Json;
          entry_key: string;
          language_code: string;
          market_code: string;
          show_from: string;
          show_until: string;
        }[];
      };
      handle_is_taken: { Args: { candidate: string; except_user_id: string }; Returns: boolean };
      has_chapter_out_after: {
        Args: { after_position: number; target_story_id: string };
        Returns: boolean;
      };
      has_html_tag: { Args: { body: string }; Returns: boolean };
      has_invisible_characters: { Args: { name: string }; Returns: boolean };
      has_other_outside_login: { Args: { account_id: string; domain: string }; Returns: boolean };
      has_own_writing: { Args: { target_user_id: string }; Returns: boolean };
      has_parental_consent: { Args: { target_user_id: string }; Returns: boolean };
      has_pro: { Args: Record<PropertyKey, never>; Returns: boolean };
      has_spotlight_consent: { Args: { person_id: string }; Returns: boolean };
      has_unsafe_link: { Args: { body: string }; Returns: boolean };
      has_workspace_account: { Args: { account_id: string; domain: string }; Returns: boolean };
      hash_email: { Args: { email: string }; Returns: string };
      held_message_ids: {
        Args: Record<PropertyKey, never>;
        Returns: {
          message_id: string;
        }[];
      };
      help_content_with_place: {
        Args: { content: Json; entry_key: string; wanted_language: string };
        Returns: Json;
      };
      hidden_title_marker: { Args: { language_code: string }; Returns: string };
      hide_banned_account: {
        Args: {
          ban: Omit<
            Database['public']['Tables']['sanctions']['Row'],
            Database['public']['Tables']['sanctions']['ComputedFields']
          >;
        };
        Returns: number;
      };
      hide_closing_account: { Args: { target_user_id: string }; Returns: undefined };
      historical_document_json: {
        Args: {
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      historical_document_text_version: { Args: Record<PropertyKey, never>; Returns: string };
      hold_abuse_image_notice: {
        Args: {
          account_words: string;
          found_case: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
          picture_words: string;
        };
        Returns: undefined;
      };
      hold_ban: {
        Args: {
          message_to_person: string;
          note_text: string;
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      home_comment_can_show: { Args: { target_comment: string }; Returns: boolean };
      home_comment_card: {
        Args: Record<PropertyKey, never>;
        Returns: {
          body: string;
          chapter_position: number;
          display_name: string;
          handle: string;
          paragraph_number: number;
          story_title: string;
        }[];
      };
      house_ad_candidates: {
        Args: { page_key: string };
        Returns: {
          ad_key: string;
          ad_rank: number;
          kind: string;
          page_slug: string;
          title_en: string;
          title_ro: string;
        }[];
      };
      house_ad_for_slot: { Args: { used_keys: string[]; wanted_page_key: string }; Returns: Json };
      hub_prompt_picks: { Args: Record<PropertyKey, never>; Returns: Json };
      hub_writing_prompts: {
        Args: { wanted_language?: string; wanted_prompt_id?: string };
        Returns: {
          campaign_slug: string;
          ends_on: string;
          is_current: boolean;
          prompt_id: string;
          prompt_kind: string;
          starts_on: string;
          tag_name: string;
          words: string;
          words_language: string;
          writer_count: number;
        }[];
      };
      import_chapter: {
        Args: { body: string; new_chapter_id: string; story_slug: string; title: string };
        Returns: Json;
      };
      initials_colour_from_retired: { Args: { colour: string }; Returns: string };
      initials_colour_names: { Args: Record<PropertyKey, never>; Returns: string[] };
      insert_class_space: {
        Args: {
          banner: Database['public']['Enums']['space_banner'];
          description: string;
          name: string;
          owner_id: string;
          rules: string;
          school: string;
        };
        Returns: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at: string | null;
          banner: Database['public']['Enums']['space_banner'];
          banner_picture_id: string | null;
          class_grade: number | null;
          class_points_on: boolean;
          created_at: string;
          crest_picture_id: string | null;
          deleted_at: string | null;
          description: string;
          handover_offered_at: string | null;
          handover_to_user_id: string | null;
          icon: string;
          id: string;
          joining: Database['public']['Enums']['space_joining'];
          kind: Database['public']['Enums']['space_kind'];
          locks_at: string | null;
          logo_picture_id: string | null;
          name: string;
          name_key: string;
          posting: Database['public']['Enums']['space_posting'];
          readers: Database['public']['Enums']['space_readers'];
          rules: string;
          school_name: string | null;
          slug: string;
          updated_at: string;
          user_id: string;
          welcome_note: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'spaces';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      instant_email_send_time: { Args: { made_at: string; person_id: string }; Returns: string };
      interface_language_codes: { Args: Record<PropertyKey, never>; Returns: string[] };
      interface_text_live: {
        Args: { wanted_locale: string };
        Returns: {
          created_at: string;
          id: string;
          is_reset: boolean;
          locale: string;
          published_at: string | null;
          show_from: string | null;
          status: string;
          text: string;
          text_key: string;
          updated_at: string;
          user_id: string;
        }[];
        SetofOptions: {
          from: '*';
          to: 'interface_text_overrides';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      interface_text_live_text: {
        Args: { wanted_key: string; wanted_locale: string };
        Returns: string;
      };
      interface_text_problems: {
        Args: { brand_names: string[]; file_placeholders: string[]; new_text: string };
        Returns: string[];
      };
      investor_months: { Args: { months: number }; Returns: Json };
      invite_code_hash: { Args: { code: string }; Returns: string };
      invite_link_language: { Args: { code: string }; Returns: string };
      invite_new_adults_to_age_check: { Args: Record<PropertyKey, never>; Returns: number };
      invite_opens_closed_market: { Args: { code: string }; Returns: boolean };
      is_account_closed_email: {
        Args: {
          queued: Omit<
            Database['public']['Tables']['email_outbox']['Row'],
            Database['public']['Tables']['email_outbox']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      is_active_member: { Args: Record<PropertyKey, never>; Returns: boolean };
      is_adult_chapter_refused: {
        Args: {
          chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      is_age_check_country_closed: { Args: { country_code: string }; Returns: boolean };
      is_any_staff_account: { Args: { account_id: string }; Returns: boolean };
      is_app_request: { Args: Record<PropertyKey, never>; Returns: boolean };
      is_blocked_with: { Args: { other_user_id: string }; Returns: boolean };
      is_child_safety_case: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      is_classics_account: { Args: { person_id: string }; Returns: boolean };
      is_email_banned: { Args: { email: string }; Returns: boolean };
      is_feature_enabled: { Args: { flag_key: string }; Returns: boolean };
      is_first_abuse_image_decider: {
        Args: { person_id: string; target_case_id: string };
        Returns: boolean;
      };
      is_forum_icon: { Args: { icon: string }; Returns: boolean };
      is_in_quiet_hours: { Args: { time_of_day: string }; Returns: boolean };
      is_interface_language: { Args: { code: string }; Returns: boolean };
      is_kept_story_row: {
        Args: { list_kind: string; page_offset: number; page_size: number };
        Returns: boolean;
      };
      is_known_time_zone: { Args: { zone_name: string }; Returns: boolean };
      is_language_of_original: {
        Args: { original_language: string; text_language: string };
        Returns: boolean;
      };
      is_moderated_away: {
        Args: { item_id: string; item_type: Database['public']['Enums']['reportable_type'] };
        Returns: boolean;
      };
      is_on_waitlist: { Args: { target_user_id: string }; Returns: boolean };
      is_open_interface_language: { Args: { code: string }; Returns: boolean };
      is_open_library_prompt: {
        Args: {
          prompt: Omit<
            Database['public']['Tables']['writing_prompts']['Row'],
            Database['public']['Tables']['writing_prompts']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      is_personal_email_domain: { Args: { domain: string }; Returns: boolean };
      is_picture_reviewer: { Args: { person_id: string }; Returns: boolean };
      is_popular_in_country: { Args: { country: string }; Returns: boolean };
      is_premium_reader: { Args: Record<PropertyKey, never>; Returns: boolean };
      is_premium_writer: { Args: Record<PropertyKey, never>; Returns: boolean };
      is_profile_website: { Args: { address: string }; Returns: boolean };
      is_reported_to_police: { Args: { target_case_id: string }; Returns: boolean };
      is_school_domain_trusted: { Args: { domain: string }; Returns: boolean };
      is_short_age_closing: { Args: { target_user_id: string }; Returns: boolean };
      is_social_provider: { Args: { provider: string }; Returns: boolean };
      is_staff: {
        Args: { required_role?: Database['public']['Enums']['staff_role'] };
        Returns: boolean;
      };
      is_staff_account: { Args: { account_id: string }; Returns: boolean };
      is_staff_domain_account: { Args: { account_id: string }; Returns: boolean };
      is_staff_email: { Args: { email: string }; Returns: boolean };
      is_staff_session: { Args: Record<PropertyKey, never>; Returns: boolean };
      is_story_language_code: { Args: { code: string }; Returns: boolean };
      is_story_list_kind: { Args: { list_kind: string }; Returns: boolean };
      is_story_restricted: { Args: { target_story_id: string }; Returns: boolean };
      is_title_without_spaces: { Args: { title: string }; Returns: boolean };
      is_under_18_or_unknown: { Args: { person_id: string }; Returns: boolean };
      is_workspace_login: {
        Args: { domain: string; login_data: Json; provider_name: string };
        Returns: boolean;
      };
      issue_banned_copy_link: { Args: { target_user_id: string }; Returns: Json };
      issue_class_certificates: {
        Args: { look?: Json; programme_name: string; results: Json; slug: string };
        Returns: Json;
      };
      issue_guardian_age_proof_names: {
        Args: { certificate_ending: string; guardian_id_ending: string; token: string };
        Returns: Json;
      };
      issue_statement_of_reasons: {
        Args: {
          about: Json;
          chosen_action: Database['public']['Enums']['statement_action'];
          facts: string;
          ground: Database['public']['Enums']['statement_ground'];
          ground_key: string;
          recipient_id: string;
        };
        Returns: string;
      };
      item_for_public_address: {
        Args: { address: string };
        Returns: {
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          owner_user_id: string;
        }[];
      };
      join_book_of_series: {
        Args: { series_slug: string; story_slug: string };
        Returns: Record<string, unknown>;
      };
      join_class_competition: { Args: { target_competition_id: string }; Returns: Json };
      join_class_space: { Args: { code: string }; Returns: Json };
      join_merge_character: {
        Args: { book_item_id: string; picks: Json; series_item_id: string };
        Returns: undefined;
      };
      join_merge_entry: {
        Args: { book_item_id: string; picks: Json; series_item_id: string };
        Returns: undefined;
      };
      join_other_items: { Args: { book_id: string; same_name_ids: string[] }; Returns: Json[] };
      join_prompt_cover_ids: { Args: Record<PropertyKey, never>; Returns: string[] };
      join_prompt_now: { Args: { wanted_language: string }; Returns: Json };
      join_prompt_promotion_now: { Args: { wanted_language: string }; Returns: string };
      join_same_name_characters: {
        Args: { book_id: string; target_series_id: string };
        Returns: Json[];
      };
      join_same_name_choice: {
        Args: { book_id: string; choice: Json; target_series_id: string };
        Returns: undefined;
      };
      join_same_name_entries: {
        Args: { book_id: string; target_series_id: string };
        Returns: Json[];
      };
      join_space: { Args: { note?: string; slug: string }; Returns: Json };
      join_tags: { Args: { kept_id: string; old_id: string }; Returns: number };
      join_use_series_character: {
        Args: {
          book_id: string;
          book_item_id: string;
          series_item_id: string;
          target_series_id: string;
        };
        Returns: undefined;
      };
      join_use_series_entry: {
        Args: {
          book_id: string;
          book_item_id: string;
          series_item_id: string;
          target_series_id: string;
        };
        Returns: undefined;
      };
      join_waitlist_at_sign_up: {
        Args: { new_user_id: string; sign_up_data: Json };
        Returns: undefined;
      };
      joined_tag_id: { Args: { typed_name: string }; Returns: string };
      jsonb_values_text: { Args: { document: Json }; Returns: string };
      keep_abuse_image_addresses: { Args: { target_evidence_id: string }; Returns: undefined };
      keep_case_text: {
        Args: { source_reference: string; target_case_id: string };
        Returns: undefined;
      };
      keep_chapter_words: {
        Args: {
          kept_body: string;
          kept_fields: Json;
          kept_title: string;
          target_chapter_id: string;
          writer_id: string;
        };
        Returns: boolean;
      };
      keep_setting: { Args: { default_value: number; setting_key: string }; Returns: number };
      keep_unpicked_chapter_version: {
        Args: {
          chapter_code: string;
          unpicked_body?: string;
          unpicked_fields?: Json;
          unpicked_title?: string;
        };
        Returns: Json;
      };
      kept_case_texts_json: { Args: { target_case_id: string }; Returns: Json };
      kept_story_row: {
        Args: {
          first_languages: string[];
          language: string;
          list_key: string;
          list_kind: string;
          ranked_country: string;
          wanted_category_slug: string;
          wanted_completion: Database['public']['Enums']['completion_status'];
          wanted_rows: number;
        };
        Returns: Json;
      };
      kept_word_line: { Args: { field: string; words: string }; Returns: Json };
      landing_about_lines_problems: {
        Args: {
          block: Json;
          block_path: string;
          fewest: number;
          field_name: string;
          line_pattern: string;
          most: number;
        };
        Returns: string[];
      };
      landing_about_problems: { Args: { block: Json; block_path: string }; Returns: string[] };
      landing_block_extra_problems: {
        Args: { block: Json; block_path: string };
        Returns: string[];
      };
      landing_block_extra_problems_before_hero: {
        Args: { block: Json; block_path: string };
        Returns: string[];
      };
      landing_block_field_rules: {
        Args: Record<PropertyKey, never>;
        Returns: {
          block_kind: string;
          field_name: string;
          is_required: boolean;
          longest: number;
        }[];
      };
      landing_class_problems: { Args: { block: Json; block_path: string }; Returns: string[] };
      landing_classics_count: { Args: Record<PropertyKey, never>; Returns: number };
      landing_complete_languages: { Args: { content: Json }; Returns: string[] };
      landing_content_beside_english: {
        Args: { content: Json; wanted_language: string };
        Returns: Json;
      };
      landing_content_in: { Args: { content: Json; kept_languages: string[] }; Returns: Json };
      landing_entries_open_on: { Args: { content: Json }; Returns: string };
      landing_entry_text_ok: { Args: { longest: number; value: Json }; Returns: boolean };
      landing_featured_cards: { Args: { content: Json }; Returns: Json };
      landing_featured_problems: { Args: { block: Json; block_path: string }; Returns: string[] };
      landing_house_ad_for_slot: {
        Args: { used_keys: string[]; wanted_page_key: string };
        Returns: Json;
      };
      landing_icon_card_problems: { Args: { block: Json; block_path: string }; Returns: string[] };
      landing_json_list: { Args: { value: Json }; Returns: Json };
      landing_language_problems: {
        Args: { content: Json; wanted_language: string };
        Returns: string[];
      };
      landing_lines_problem: {
        Args: { block: Json; block_path: string; fewest: number; field_name: string; most: number };
        Returns: string;
      };
      landing_link_card: { Args: { page_slug: string; wanted_language?: string }; Returns: Json };
      landing_missing_words: {
        Args: { content: Json; wanted_language: string };
        Returns: string[];
      };
      landing_open_languages: { Args: { complete_languages: string[] }; Returns: string[] };
      landing_other_languages: { Args: { content: Json }; Returns: string[] };
      landing_page: { Args: { page_slug: string; wanted_language?: string }; Returns: Json };
      landing_page_live_version: {
        Args: { target_page_id: string };
        Returns: {
          content: NonNullable<Json>;
          created_at: string;
          id: string;
          languages: string[];
          page_id: string;
          published_at: string | null;
          show_from: string | null;
          status: string;
          take_down_on: string | null;
          updated_at: string;
          user_id: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'landing_page_versions';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      landing_page_pictures: { Args: { content: Json }; Returns: Json };
      landing_page_problems: { Args: { content: Json; page_type: string }; Returns: string[] };
      landing_page_slug_problem: { Args: { wanted_slug: string }; Returns: string };
      landing_paragraphs: {
        Args: { chapter_body: string; keeps_every_line: boolean };
        Returns: {
          passage: string;
          place: number;
        }[];
      };
      landing_passage: { Args: { skip_slug?: string; wanted_language?: string }; Returns: Json };
      landing_picture_problems: { Args: { block: Json; block_path: string }; Returns: string[] };
      landing_picture_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      landing_plan_card_count: { Args: { words: string }; Returns: number };
      landing_plan_lines: { Args: { words: string }; Returns: string[] };
      landing_plan_problems: { Args: { block: Json; block_path: string }; Returns: string[] };
      landing_plan_row_shape: { Args: { column_count: number; words: string }; Returns: string };
      landing_plan_sample_problems: {
        Args: { block: Json; block_path: string };
        Returns: string[];
      };
      landing_reading_sample_problems: {
        Args: { block: Json; block_path: string };
        Returns: string[];
      };
      landing_reminder_json: { Args: { content: Json; target_page_id: string }; Returns: Json };
      landing_row_icon_problems: { Args: { block: Json; block_path: string }; Returns: string[] };
      landing_search_problems: { Args: { search: Json }; Returns: string[] };
      landing_signature_problems: { Args: { block: Json; block_path: string }; Returns: string[] };
      landing_space_problems: { Args: { block: Json; block_path: string }; Returns: string[] };
      landing_text_problem: {
        Args: {
          block: Json;
          field_name: string;
          field_path: string;
          is_required: boolean;
          language_code: string;
          longest: number;
        };
        Returns: string;
      };
      landing_together_problems: { Args: { block: Json; block_path: string }; Returns: string[] };
      landing_tool_field_rules: {
        Args: Record<PropertyKey, never>;
        Returns: {
          block_kind: string;
          field_name: string;
          is_required: boolean;
          longest: number;
        }[];
      };
      landing_tool_problems: { Args: { block: Json; block_path: string }; Returns: string[] };
      landing_two_language_problems: {
        Args: { content: Json; page_type: string };
        Returns: string[];
      };
      landing_unknown_languages: { Args: { content: Json }; Returns: string[] };
      landing_words_places: {
        Args: { content: Json };
        Returns: {
          holder: Json;
          path: string;
        }[];
      };
      landing_words_this_month: { Args: Record<PropertyKey, never>; Returns: number };
      landing_writers_this_month: { Args: Record<PropertyKey, never>; Returns: number };
      landing_youngest_ratings: {
        Args: { content: Json };
        Returns: Database['public']['Enums']['story_rating'][];
      };
      language_countries_without_help: { Args: { language_code: string }; Returns: string[] };
      language_missing_word_lists: { Args: { language_code: string }; Returns: string[] };
      language_moderator_counts: {
        Args: Record<PropertyKey, never>;
        Returns: {
          code: string;
          is_interface: boolean;
          moderators: number;
          status: Database['public']['Enums']['language_status'];
        }[];
      };
      language_opening_checks: {
        Args: Record<PropertyKey, never>;
        Returns: {
          are_report_texts_checked: boolean;
          code: string;
          countries_without_help: string[];
          missing_names: number;
          missing_word_lists: string[];
        }[];
      };
      latest_age_proof: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      latest_age_proof_request: {
        Args: { target_user_id: string };
        Returns: {
          created_at: string;
          decided_at: string | null;
          decision_reason: string | null;
          guardian_confirmed: boolean;
          id: string;
          is_for_birth_date: boolean;
          proof_deleted_at: string | null;
          proof_route: string | null;
          proof_sent_at: string | null;
          status: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'manual_age_checks';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      latest_legal_version: {
        Args: { document_slug: string; wanted_language: string };
        Returns: string;
      };
      latest_manual_age_check: { Args: { target_user_id: string }; Returns: Json };
      latest_material_legal_version: { Args: { target_document_id: string }; Returns: string };
      latest_place_json: { Args: { target_story_id: string }; Returns: Json };
      latin_capitals: { Args: { name: string }; Returns: string };
      launch_task: { Args: Record<PropertyKey, never>; Returns: Json };
      layout_amount_rows: {
        Args: { allow_headings: boolean; field_name: string; value: Json };
        Returns: Json;
      };
      layout_fields_missing: { Args: { fields: Json; layout: string }; Returns: string[] };
      layout_fields_summary: { Args: { chapter_layout: string; fields: Json }; Returns: Json };
      layout_list: { Args: { field_name: string; max_items: number; value: Json }; Returns: Json };
      layout_number: {
        Args: { field_name: string; highest: number; lowest: number; value: Json; whole: boolean };
        Returns: number;
      };
      layout_picture: { Args: { field_name: string; value: Json }; Returns: Json };
      layout_picture_ids: { Args: { fields: Json }; Returns: string[] };
      layout_short_list: {
        Args: { field_name: string; max_items: number; max_length: number; value: Json };
        Returns: Json;
      };
      layout_steps: { Args: { layout: string; value: Json }; Returns: Json };
      layout_text: {
        Args: { field_name: string; many_lines?: boolean; max_length: number; value: Json };
        Returns: string;
      };
      layout_ticks: { Args: { allowed: string[]; field_name: string; value: Json }; Returns: Json };
      leave_class_competition: { Args: { target_competition_id: string }; Returns: Json };
      leave_first_readers: { Args: { item_id: string }; Returns: undefined };
      leave_space: { Args: { slug: string }; Returns: undefined };
      leave_story_prompt: { Args: { story_slug: string }; Returns: boolean };
      legal_documents_to_accept: {
        Args: { target_user_id: string };
        Returns: {
          created_at: string;
          id: string;
          needs_acceptance: boolean;
          slug: string;
          sort_order: number;
          updated_at: string;
        }[];
        SetofOptions: {
          from: '*';
          to: 'legal_documents';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      library_is_open_to: {
        Args: {
          owner: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
          viewer_id: string;
        };
        Returns: boolean;
      };
      library_languages: { Args: { wanted_kind?: string; wanted_topic?: string }; Returns: Json };
      library_prompt_address: {
        Args: {
          prompt: Omit<
            Database['public']['Tables']['writing_prompts']['Row'],
            Database['public']['Tables']['writing_prompts']['ComputedFields']
          >;
        };
        Returns: string;
      };
      library_prompt_cards: {
        Args: { prompt_ids: string[]; wanted_language: string };
        Returns: Json;
      };
      library_prompt_page: {
        Args: { prompt_number: number; wanted_language: string };
        Returns: Json;
      };
      library_prompt_speaks: {
        Args: {
          prompt: Omit<
            Database['public']['Tables']['writing_prompts']['Row'],
            Database['public']['Tables']['writing_prompts']['ComputedFields']
          >;
          wanted_language: string;
        };
        Returns: boolean;
      };
      like_chapter: {
        Args: { chapter_code: string; should_like: boolean; story_slug: string };
        Returns: Json;
      };
      like_state_of: { Args: { target_chapter_id: string }; Returns: Json };
      like_story: { Args: { should_like: boolean; story_slug: string }; Returns: Json };
      likeable_story_id: { Args: { story_slug: string }; Returns: string };
      link_card_chapter_details: { Args: { target_chapter_id: string }; Returns: Json };
      link_card_cms_version_counts: {
        Args: {
          version_row: Omit<
            Database['public']['Tables']['cms_versions']['Row'],
            Database['public']['Tables']['cms_versions']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      link_card_cover_is_outdated: {
        Args: {
          card: Omit<
            Database['public']['Tables']['link_cards']['Row'],
            Database['public']['Tables']['link_cards']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      link_card_cover_is_plain: {
        Args: {
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      link_card_details: { Args: { kind: string; subject: string }; Returns: Json };
      link_card_drawing_version: { Args: Record<PropertyKey, never>; Returns: string };
      link_card_fingerprint: { Args: { details: Json }; Returns: string };
      link_card_fixed_details: { Args: { kind: string; subject: string }; Returns: Json };
      link_card_fixed_language: { Args: { subject: string }; Returns: string };
      link_card_fixed_subject: { Args: { card_language: string }; Returns: string };
      link_card_guide_details: { Args: { version_id: string }; Returns: Json };
      link_card_has_rare_signs: { Args: { details: Json }; Returns: boolean };
      link_card_help_details: { Args: { version_id: string }; Returns: Json };
      link_card_home_words: { Args: { card_language: string }; Returns: Json };
      link_card_lacks_book: {
        Args: {
          card: Omit<
            Database['public']['Tables']['link_cards']['Row'],
            Database['public']['Tables']['link_cards']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      link_card_landing_block: { Args: { block: Json; card_language: string }; Returns: Json };
      link_card_landing_details: { Args: { subject: string }; Returns: Json };
      link_card_landing_languages: { Args: { content: Json }; Returns: string[] };
      link_card_landing_subject: {
        Args: { card_language: string; version_id: string };
        Returns: string;
      };
      link_card_language: { Args: { language_code: string }; Returns: string };
      link_card_mark: {
        Args: { create_row: boolean; kind: string; subject: string };
        Returns: undefined;
      };
      link_card_mark_cover_story: { Args: { picture_id: string }; Returns: undefined };
      link_card_mark_space_threads: { Args: { target_space_id: string }; Returns: undefined };
      link_card_mark_story_chapters: { Args: { target_story_id: string }; Returns: undefined };
      link_card_mark_website_due: { Args: Record<PropertyKey, never>; Returns: number };
      link_card_of: { Args: { kind: string; subject: string }; Returns: Json };
      link_card_one_a_language_details: { Args: { kind: string; subject: string }; Returns: Json };
      link_card_own_cover: {
        Args: {
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      link_card_queue_deletion: { Args: { names: string[] }; Returns: undefined };
      link_card_site_covers: { Args: { card_language: string }; Returns: Json };
      link_card_space_details: { Args: { target_space_id: string }; Returns: Json };
      link_card_story_details: { Args: { story_id: string }; Returns: Json };
      link_card_thread_details: { Args: { target_thread_id: string }; Returns: Json };
      link_card_withdraw_covers: { Args: Record<PropertyKey, never>; Returns: undefined };
      link_card_worker_claim: { Args: { batch_size?: number }; Returns: Json };
      link_card_worker_files_deleted: { Args: { names: string[] }; Returns: number };
      link_card_worker_release: {
        Args: { is_failure: boolean; target_card_id: string };
        Returns: undefined;
      };
      link_card_worker_save: { Args: { items: Json }; Returns: Json };
      link_card_writer_details: { Args: { person_id: string }; Returns: Json };
      link_card_writer_name: { Args: { handle: string; pen_name: string }; Returns: string };
      list_default_sort: { Args: { list_kind: string }; Returns: string };
      list_holds_story: {
        Args: {
          list_key: string;
          list_kind: string;
          target: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      list_my_sessions: {
        Args: Record<PropertyKey, never>;
        Returns: {
          is_current: boolean;
          last_active_at: string;
          session_id: string;
          started_at: string;
          user_agent: string;
        }[];
      };
      list_page_background: {
        Args: { list_key: string; list_kind: string; visitor_country: string };
        Returns: string;
      };
      list_page_line: {
        Args: { list_key: string; list_kind: string; page_language: string };
        Returns: Json;
      };
      list_page_target: {
        Args: { list_key: string; list_kind: string };
        Returns: {
          category_id: string;
          tag_id: string;
        }[];
      };
      listed_stories: {
        Args: {
          category_slug: string;
          completion: Database['public']['Enums']['completion_status'];
          language: string;
          list_key: string;
          list_kind: string;
          meaning_story_ids?: string[];
        };
        Returns: {
          ai_disclosure: Database['public']['Enums']['ai_disclosure'];
          ai_undisclosed_labelled_at: string | null;
          blurb: string;
          card_colour: string | null;
          category_id: string;
          class_only: boolean;
          class_space_id: string | null;
          classic_author_id: string | null;
          comment_audience: string;
          comments_enabled: boolean;
          comments_paused_until: string | null;
          completion_status: Database['public']['Enums']['completion_status'];
          content_note: string;
          context_note: string | null;
          context_note_views: NonNullable<Json>;
          cover_accent: string | null;
          cover_background: string | null;
          cover_design: string | null;
          cover_hidden_at: string | null;
          cover_kind: Database['public']['Enums']['cover_kind'];
          cover_square_path: string | null;
          cover_style: Database['public']['Enums']['cover_style'];
          cover_tall_path: string | null;
          cover_title_font: Database['public']['Enums']['cover_title_font'];
          created_at: string;
          deals_with_abuse_or_coercion: boolean;
          deleted_at: string | null;
          edition_of_story_id: string | null;
          first_published_at: string | null;
          first_published_year: number | null;
          genre_slugs: string[];
          hidden_in_countries: string[];
          id: string;
          is_app_only: boolean;
          is_fan_fiction: boolean;
          is_parody: boolean;
          language_code: string;
          last_chapter_published_at: string | null;
          mature_content: boolean;
          mood_slugs: string[];
          picture_sharing_enabled: boolean;
          play_cast: NonNullable<Json>;
          quote_cards_enabled: boolean;
          rank_badge_tag_ids: string[] | null;
          rating: Database['public']['Enums']['story_rating'];
          rating_reasons: Database['public']['Enums']['story_rating_reason'][];
          set_in_countries: string[];
          slug: string;
          title: string;
          title_hidden_at: string | null;
          updated_at: string;
          user_id: string;
          visibility: Database['public']['Enums']['story_visibility'];
          writing_prompt_id: string | null;
        }[];
        SetofOptions: {
          from: '*';
          to: 'stories';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      listed_story_ids: {
        Args: {
          category_slug: string;
          completion: Database['public']['Enums']['completion_status'];
          language: string;
          list_key: string;
          list_kind: string;
          meaning_story_ids?: string[];
          only_story_ids?: string[];
        };
        Returns: {
          story_id: string;
        }[];
      };
      live_ban_with_copy: {
        Args: { target_user_id: string };
        Returns: {
          age_reason: string | null;
          applied_by_user_id: string;
          case_id: string | null;
          created_at: string;
          ends_at: string | null;
          id: string;
          kind: Database['public']['Enums']['sanction_kind'];
          lift_reason: string | null;
          lifted_at: string | null;
          lifted_by_user_id: string | null;
          note: string;
          starts_at: string;
          updated_at: string;
          user_id: string;
          was_under_18: boolean | null;
        };
        SetofOptions: {
          from: '*';
          to: 'sanctions';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      llms_landing_slugs: { Args: Record<PropertyKey, never>; Returns: Json };
      locked_sponsor_campaign: {
        Args: {
          allowed_states: Database['public']['Enums']['sponsor_campaign_state'][];
          target_campaign_id: string;
        };
        Returns: {
          alt_en: string;
          alt_ro: string;
          category_slug: string | null;
          contest_id: string | null;
          created_at: string;
          discount_code: string;
          ends_on: string | null;
          id: string;
          link_url: string;
          name: string;
          picture_id: string | null;
          placement: Database['public']['Enums']['sponsor_placement'];
          review_checks: string[];
          review_note: string;
          reviewed_at: string | null;
          reviewer_user_id: string | null;
          sponsor_id: string;
          starts_on: string | null;
          state: Database['public']['Enums']['sponsor_campaign_state'];
          submitted_at: string | null;
          target_categories: string[];
          target_languages: string[];
          target_tags: string[];
          text_en: string;
          text_ro: string;
          updated_at: string;
          user_id: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'sponsor_campaigns';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      log_account_change: {
        Args: {
          action_taken: string;
          target_user_id: string;
          values_after: Json;
          values_before: Json;
        };
        Returns: undefined;
      };
      log_calls: { Args: { entries: Json }; Returns: number };
      log_sensitive_read: {
        Args: {
          affected_user_id?: string;
          read_kind: string;
          target_row_id?: string;
          target_table: string;
        };
        Returns: string;
      };
      log_space_action: {
        Args: {
          about_thread_id: string;
          about_user_id: string;
          action_taken: string;
          details?: Json;
          note: string;
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      log_staff_action: {
        Args: {
          action_taken: string;
          affected_user_id?: string;
          reason_given?: string;
          target_row_id?: string;
          target_table: string;
          values_after?: Json;
          values_before?: Json;
        };
        Returns: string;
      };
      log_thread_moderation: {
        Args: {
          action_taken: string;
          reason: string;
          thread: Omit<
            Database['public']['Tables']['forum_threads']['Row'],
            Database['public']['Tables']['forum_threads']['ComputedFields']
          >;
          values_after: Json;
          values_before: Json;
        };
        Returns: undefined;
      };
      main_time_zone_of_country: { Args: { country: string }; Returns: string };
      make_bible_sections: {
        Args: { plan_story_id: string; writer_id: string };
        Returns: undefined;
      };
      make_class_invite: {
        Args: { admits?: number; slug: string; valid_days?: number };
        Returns: Json;
      };
      make_first_reader_copy: {
        Args: {
          chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
          questions: string[];
        };
        Returns: {
          body: string;
          chapter_id: string;
          chapter_place: NonNullable<Json>;
          chapter_title: string;
          created_at: string;
          ended_at: string | null;
          id: string;
          language_code: string;
          layout: string;
          pictures_left_out: boolean;
          poem_alignment: string;
          questions: string[];
          rating: Database['public']['Enums']['story_rating'];
          show_line_numbers: boolean;
          story_id: string;
          story_title: string;
          text_removed_at: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'first_reader_copies';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      make_quote_card: { Args: { chapter_code: string; story_slug: string }; Returns: Json };
      manual_decision_result: {
        Args: { current_result: Database['public']['Enums']['age_check_result']; decision: string };
        Returns: Database['public']['Enums']['age_check_result'];
      };
      mark_chapter_last: {
        Args: {
          chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      mark_completed_stories_last: { Args: Record<PropertyKey, never>; Returns: number };
      mark_conversation_read: { Args: { other_handle: string }; Returns: undefined };
      mark_forum_thread_answer: {
        Args: { post_number?: number; thread_number: number };
        Returns: Json;
      };
      mark_forum_thread_read: {
        Args: { thread_number: number; up_to_post: number };
        Returns: undefined;
      };
      mark_forums_read: { Args: { forum_slug?: string }; Returns: undefined };
      mark_learning_step: { Args: { is_done: boolean; target_day: number }; Returns: boolean };
      mark_link_cards_in_every_language: { Args: { group_size?: number }; Returns: number };
      mark_link_cards_with_rare_signs: { Args: { group_size?: number }; Returns: number };
      mark_notifications_read: { Args: { notification_ids?: string[] }; Returns: number };
      mark_readers_choice: {
        Args: {
          competition: Omit<
            Database['public']['Tables']['class_competitions']['Row'],
            Database['public']['Tables']['class_competitions']['ComputedFields']
          >;
          space: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      market_change_problem: {
        Args: {
          new_legal_check: Database['public']['Enums']['legal_check_status'];
          new_status: Database['public']['Enums']['market_status'];
          target: Omit<
            Database['public']['Tables']['markets']['Row'],
            Database['public']['Tables']['markets']['ComputedFields']
          >;
        };
        Returns: string;
      };
      marketing_email_allowed: { Args: { target_user_id: string }; Returns: boolean };
      mask_email: { Args: { address: string }; Returns: string };
      masked_email: { Args: { address: string }; Returns: string };
      matching_bible_section: {
        Args: { other_section_id: string; target_story_id: string };
        Returns: string;
      };
      matching_story_archive_owner: {
        Args: { given_birth_year: number; given_name: string };
        Returns: string;
      };
      mature_check_needed_here: { Args: Record<PropertyKey, never>; Returns: boolean };
      mature_gate_for: {
        Args: {
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: string;
      };
      may_change_own_avatar: { Args: Record<PropertyKey, never>; Returns: boolean };
      may_confirm_ban: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      may_feature_writer: { Args: { person_id: string }; Returns: boolean };
      may_keep_writing: { Args: { other_id: string; writer_id: string }; Returns: boolean };
      may_read_case_in_firefox: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      may_review_pictures: { Args: Record<PropertyKey, never>; Returns: boolean };
      may_see_case: { Args: { case_is_safeguarding: boolean }; Returns: boolean };
      may_see_march_numbers: { Args: Record<PropertyKey, never>; Returns: boolean };
      may_send_banned_copy: { Args: Record<PropertyKey, never>; Returns: boolean };
      may_spotlight_writer: { Args: { person_id: string }; Returns: boolean };
      may_translate_case: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      meaning_worker_claim: { Args: { batch_size?: number; worker_key: string }; Returns: Json };
      meaning_worker_key_matches: { Args: { worker_key: string }; Returns: boolean };
      meaning_worker_save: { Args: { items: Json; worker_key: string }; Returns: number };
      member_country_codes: { Args: Record<PropertyKey, never>; Returns: string[] };
      member_country_problem: {
        Args: { candidate: string; target_user_id: string };
        Returns: string;
      };
      member_detail_problem: {
        Args: { detail_name: string; new_value: string; target_user_id: string };
        Returns: string;
      };
      member_handle_problem: {
        Args: { candidate: string; target_user_id: string };
        Returns: string;
      };
      member_hint_key_is_known: { Args: { wanted_key: string }; Returns: boolean };
      member_pieces: {
        Args: Record<PropertyKey, never>;
        Returns: {
          chapter_id: string;
          member_id: string;
          place: number;
          published_at: string;
          published_on: string;
          story_id: string;
        }[];
      };
      message_age_group: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: string;
      };
      message_audience_of: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: Database['public']['Enums']['message_audience'];
      };
      message_body_for: {
        Args: {
          message: Omit<
            Database['public']['Tables']['messages']['Row'],
            Database['public']['Tables']['messages']['ComputedFields']
          >;
          reader_id: string;
        };
        Returns: string;
      };
      message_email_choices: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      message_email_items: {
        Args: {
          queued: Omit<
            Database['public']['Tables']['email_outbox']['Row'],
            Database['public']['Tables']['email_outbox']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      message_email_send_time: { Args: { person_id: string; queued_at: string }; Returns: string };
      message_with_context: { Args: { reported_message_id: string }; Returns: Json };
      messaging_partner: {
        Args: { wanted_handle: string };
        Returns: {
          adults_may_message: boolean;
          age_check_method: Database['public']['Enums']['age_check_method'] | null;
          age_check_result: Database['public']['Enums']['age_check_result'];
          age_checked_at: string | null;
          age_country_email_due_at: string | null;
          age_email_claimed_at: string | null;
          age_warning_sent_at: string | null;
          age_warning_sent_for: string | null;
          appearance_saved_at: string | null;
          avatar_picture_id: string | null;
          avatar_recipe: Json | null;
          bio: string;
          birth_date: string | null;
          birth_month: number | null;
          birth_year: number | null;
          birthday_month: number | null;
          checks_personal_details: boolean | null;
          colour_mode: string;
          confirm_reminder_attempts: number;
          confirm_reminder_claimed_at: string | null;
          confirm_reminder_sent_at: string | null;
          consent_grace_until: string | null;
          country_chosen_at: string | null;
          country_code: string | null;
          created_at: string;
          deleted_at: string | null;
          founding_member_since: string | null;
          handle: string | null;
          handle_changed_at: string | null;
          handle_skeleton: string | null;
          handle_slug: string | null;
          headline: string;
          high_contrast: boolean;
          highest_rank_notified: Database['public']['Enums']['writer_rank'] | null;
          id: string;
          initials_colour: string;
          is_staff_account: boolean;
          last_active_at: string | null;
          legal_region_code: string;
          less_motion: boolean;
          library_visible_to: Database['public']['Enums']['library_audience'];
          locale: string;
          look: string;
          marketing_email_opt_in: boolean;
          mature_content_ok_at: string | null;
          message_emails_on: boolean | null;
          message_quiet_from: string | null;
          message_quiet_hours_on: boolean | null;
          message_quiet_until: string | null;
          messages_from: Database['public']['Enums']['message_audience'] | null;
          onboarded_at: string | null;
          pen_name: string | null;
          pen_name_changed_at: string | null;
          pro_reason: string | null;
          pro_until: string | null;
          profile_visible_to: Database['public']['Enums']['profile_audience'] | null;
          reading_languages: string[] | null;
          region_code: string | null;
          rules_walkthrough_seen_at: string | null;
          shows_in_writing_now: boolean | null;
          shows_online_status: boolean;
          shows_reader_level: boolean;
          shows_stories_in_search: boolean | null;
          signature: string | null;
          signature_picture_id: string | null;
          suggest_me: boolean | null;
          suggests_from_reading: boolean | null;
          teacher_badge_since: string | null;
          time_zone: string | null;
          updated_at: string;
          website_url: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'profiles';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      metric_on: {
        Args: { for_day: string; wanted_market?: string; wanted_metric: string };
        Returns: number;
      };
      micah_recipe_from_open_peeps: { Args: { old: Json }; Returns: Json };
      moderate_item: {
        Args: {
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          note_text: string;
          owner_user_id: string;
          source_case_id: string;
          wanted_state: Database['public']['Enums']['moderated_state'];
        };
        Returns: string;
      };
      moderated_state_of: {
        Args: { item_id: string; item_type: Database['public']['Enums']['reportable_type'] };
        Returns: Database['public']['Enums']['moderated_state'];
      };
      more_by_writer: { Args: { story_slug: string }; Returns: Json };
      most_used_story_languages: { Args: Record<PropertyKey, never>; Returns: string[] };
      move_bible_section: { Args: { new_position: number; section_id: string }; Returns: Json };
      move_chapter: { Args: { chapter_code: string; direction: number }; Returns: Json };
      move_chapter_scene: { Args: { new_position: number; scene_id: string }; Returns: Json };
      move_plan_item_to_series: { Args: { item_id: string; item_kind: string }; Returns: Json };
      move_series_book: {
        Args: { direction: string; series_slug: string; target_story_id: string };
        Returns: undefined;
      };
      move_tag_links: {
        Args: { kept_id: string; old_id: string; old_normalised: string };
        Returns: undefined;
      };
      my_account_deletion: { Args: Record<PropertyKey, never>; Returns: Json };
      my_account_deletion_effects: { Args: Record<PropertyKey, never>; Returns: Json };
      my_adults_switch_stops_chat: {
        Args: { caller_id: string; partner_id: string };
        Returns: boolean;
      };
      my_age_check: { Args: Record<PropertyKey, never>; Returns: Json };
      my_app_access: { Args: Record<PropertyKey, never>; Returns: string };
      my_archive_email_hash: { Args: Record<PropertyKey, never>; Returns: string };
      my_bible_entry: {
        Args: { target_entry_id: string };
        Returns: {
          body: string;
          created_at: string;
          id: string;
          is_private: boolean;
          section_id: string;
          series_id: string | null;
          show_from_chapter_id: string | null;
          story_id: string;
          tags: string[];
          title: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'story_bible_entries';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      my_bible_section: {
        Args: { target_section_id: string };
        Returns: {
          created_at: string;
          id: string;
          is_private: boolean;
          name: string;
          position: number;
          preset: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'story_bible_sections';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      my_blocked_accounts: {
        Args: Record<PropertyKey, never>;
        Returns: {
          blocked_at: string;
          display_name: string;
          handle: string;
        }[];
      };
      my_certificates: { Args: Record<PropertyKey, never>; Returns: Json };
      my_chapter_comments: {
        Args: {
          older_than?: string;
          older_than_id?: string;
          only_story_slug?: string;
          page_size?: number;
        };
        Returns: Json;
      };
      my_chapter_last_state: { Args: { chapter_code: string }; Returns: Json };
      my_chapter_plan: {
        Args: { chapter_code: string };
        Returns: {
          act_id: string | null;
          chapter_id: string;
          created_at: string;
          kind: string;
          location: string;
          planning_status: string;
          pov_character_id: string | null;
          pov_is_narrator: boolean;
          story_id: string;
          summary: string;
          updated_at: string;
          user_id: string;
          word_target: number | null;
          world_date: string;
          world_sort: number | null;
        };
        SetofOptions: {
          from: '*';
          to: 'chapter_plans';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      my_chapter_scene: {
        Args: { target_scene_id: string };
        Returns: {
          chapter_id: string;
          created_at: string;
          id: string;
          position: number;
          pov_character_id: string | null;
          status: string;
          story_id: string;
          summary: string;
          title: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'chapter_scenes';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      my_chapter_versions: { Args: { chapter_code: string }; Returns: Json };
      my_class_choices: { Args: Record<PropertyKey, never>; Returns: Json };
      my_class_contests: {
        Args: Record<PropertyKey, never>;
        Returns: {
          class_name: string;
          contest_name: string;
          ends_on: string;
          space_slug: string;
        }[];
      };
      my_conversations: {
        Args: Record<PropertyKey, never>;
        Returns: {
          has_unread: boolean;
          is_request_to_me: boolean;
          last_message_at: string;
          last_message_from_me: boolean;
          last_message_preview: string;
          other_display_name: string;
          other_handle: string;
          said_no_thanks: boolean;
          status: Database['public']['Enums']['conversation_status'];
        }[];
      };
      my_criteria_templates: { Args: Record<PropertyKey, never>; Returns: Json };
      my_data_export: { Args: Record<PropertyKey, never>; Returns: Json };
      my_data_requests: { Args: Record<PropertyKey, never>; Returns: Json };
      my_discover_cards: { Args: Record<PropertyKey, never>; Returns: Json };
      my_embeds: { Args: { embed_ids: string[] }; Returns: Json };
      my_finish_account: { Args: Record<PropertyKey, never>; Returns: Json };
      my_followed_threads: { Args: { how_many?: number }; Returns: Json };
      my_followers: {
        Args: Record<PropertyKey, never>;
        Returns: {
          display_name: string;
          followed_at: string;
          handle: string;
        }[];
      };
      my_follows: { Args: Record<PropertyKey, never>; Returns: Json };
      my_greeting: { Args: Record<PropertyKey, never>; Returns: Json };
      my_guess_game: { Args: { story_slug: string }; Returns: Json };
      my_guess_game_paragraphs: {
        Args: { chapter_code: string; story_slug: string };
        Returns: {
          paragraph_key: string;
          passage: string;
        }[];
      };
      my_home_comment_invitations: {
        Args: Record<PropertyKey, never>;
        Returns: {
          answer: string;
          body: string;
          chapter_position: number;
          pick_id: string;
          story_title: string;
        }[];
      };
      my_kept_sketch: { Args: Record<PropertyKey, never>; Returns: Json };
      my_legal_documents_to_accept: {
        Args: Record<PropertyKey, never>;
        Returns: {
          change_summary: string;
          document_slug: string;
          version_label: string;
        }[];
      };
      my_library: { Args: Record<PropertyKey, never>; Returns: Json };
      my_live_chapter: {
        Args: { chapter_code: string };
        Returns: {
          code: string;
          created_at: string;
          deleted_at: string | null;
          draft_body: string;
          draft_layout_fields: Json | null;
          draft_saved_at: string | null;
          draft_title: string;
          draft_version: number;
          edited_at: string | null;
          first_published_at: string | null;
          id: string;
          is_last: boolean;
          is_poem: boolean;
          kind: string;
          last_published_at: string | null;
          layout: string;
          own_rating: Database['public']['Enums']['story_rating'] | null;
          poem_alignment: string;
          position: number;
          published_body: string | null;
          published_layout_fields: Json | null;
          published_title: string | null;
          published_word_count: number | null;
          scheduled_for: string | null;
          show_line_numbers: boolean;
          status: Database['public']['Enums']['chapter_status'];
          story_id: string;
          tell_followers: boolean;
          translation_of_chapter_id: string | null;
          unpublished_at: string | null;
          updated_at: string;
          user_id: string;
          word_count: number;
        };
        SetofOptions: {
          from: '*';
          to: 'chapters';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      my_live_story_id: { Args: { story_slug: string }; Returns: string };
      my_login_methods: { Args: Record<PropertyKey, never>; Returns: Json };
      my_member_hints: { Args: Record<PropertyKey, never>; Returns: Json };
      my_message_settings: { Args: Record<PropertyKey, never>; Returns: Json };
      my_moderator_mail: {
        Args: Record<PropertyKey, never>;
        Returns: {
          last_message_at: string;
          reference: string;
          statement_reference: string;
          status: string;
          subject: string;
          team_replied_last: boolean;
        }[];
      };
      my_moderator_mail_thread: { Args: { thread_reference: string }; Returns: Json };
      my_notification_email_settings: { Args: Record<PropertyKey, never>; Returns: Json };
      my_notifications: { Args: { older_than?: string; page_size?: number }; Returns: Json };
      my_onboarding: { Args: Record<PropertyKey, never>; Returns: Json };
      my_parental_consent: { Args: Record<PropertyKey, never>; Returns: Json };
      my_pending_pictures: {
        Args: Record<PropertyKey, never>;
        Returns: {
          attempts: number;
          kind: Database['public']['Enums']['picture_kind'];
          picture_id: string;
        }[];
      };
      my_picture_states: { Args: { picture_ids: string[] }; Returns: Json };
      my_place_in_chapter: { Args: { chapter_code: string; story_slug: string }; Returns: Json };
      my_plan_item_kind: { Args: { target_item_id: string }; Returns: string };
      my_planned_story_id: { Args: { story_slug: string }; Returns: string };
      my_premium: { Args: Record<PropertyKey, never>; Returns: Json };
      my_privacy_settings: { Args: Record<PropertyKey, never>; Returns: Json };
      my_quote_card_picture: { Args: Record<PropertyKey, never>; Returns: Json };
      my_reading_goal: { Args: Record<PropertyKey, never>; Returns: Json };
      my_reading_habit: { Args: Record<PropertyKey, never>; Returns: Json };
      my_reading_languages: { Args: Record<PropertyKey, never>; Returns: string[] };
      my_reading_lists: { Args: Record<PropertyKey, never>; Returns: Json };
      my_report_detail_requests: {
        Args: Record<PropertyKey, never>;
        Returns: {
          asked_at: string;
          question: string;
          reason: Database['public']['Enums']['report_reason'];
          report_reference: string;
          request_id: string;
        }[];
      };
      my_reports: { Args: Record<PropertyKey, never>; Returns: Json };
      my_sanctions: {
        Args: Record<PropertyKey, never>;
        Returns: {
          ends_at: string;
          kind: Database['public']['Enums']['sanction_kind'];
          starts_at: string;
        }[];
      };
      my_series: { Args: Record<PropertyKey, never>; Returns: Json };
      my_series_id: { Args: { series_slug: string }; Returns: string };
      my_series_item_home: { Args: { item_id: string; item_kind: string }; Returns: string };
      my_signature: { Args: Record<PropertyKey, never>; Returns: Json };
      my_space_age_group: {
        Args: Record<PropertyKey, never>;
        Returns: Database['public']['Enums']['space_age_group'];
      };
      my_staff_areas: {
        Args: Record<PropertyKey, never>;
        Returns: {
          access: string;
          area: string;
        }[];
      };
      my_staff_session_ended: { Args: Record<PropertyKey, never>; Returns: boolean };
      my_staff_sign_in: { Args: Record<PropertyKey, never>; Returns: Json };
      my_statements: { Args: Record<PropertyKey, never>; Returns: Json };
      my_story_archive: { Args: Record<PropertyKey, never>; Returns: Json };
      my_story_character: {
        Args: { target_character_id: string };
        Returns: {
          created_at: string;
          custom_values: NonNullable<Json>;
          first_appearance_chapter_id: string | null;
          gender: string | null;
          id: string;
          is_private: boolean;
          map_x: number | null;
          map_y: number | null;
          name: string;
          picture_alt: string;
          picture_id: string | null;
          public_sheet_parts: string[];
          role: string;
          series_id: string | null;
          sheet: NonNullable<Json>;
          show_from_chapter_id: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'story_characters';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      my_story_event: {
        Args: { target_event_id: string };
        Returns: {
          created_at: string;
          description: string;
          display_date: string;
          id: string;
          is_private: boolean;
          show_from_chapter_id: string | null;
          sort_value: number;
          story_id: string;
          title: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'story_events';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      my_story_idea: {
        Args: { target_idea_id: string };
        Returns: {
          body: string;
          created_at: string;
          done_at: string | null;
          id: string;
          kind: string;
          outcome: string;
          series_id: string | null;
          story_id: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'story_ideas';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      my_story_plans: { Args: Record<PropertyKey, never>; Returns: Json };
      my_story_prompt: { Args: { story_slug: string }; Returns: Json };
      my_story_readers_waiting: { Args: { story_slug: string }; Returns: number };
      my_support_ticket: { Args: { ticket_number: number }; Returns: Json };
      my_support_tickets: {
        Args: Record<PropertyKey, never>;
        Returns: {
          category: Database['public']['Enums']['support_ticket_category'];
          created_at: string;
          last_message_at: string;
          number: number;
          status: Database['public']['Enums']['support_ticket_status'];
          subject: string;
          team_replied_last: boolean;
        }[];
      };
      my_teacher_check: { Args: Record<PropertyKey, never>; Returns: Json };
      my_team_message: { Args: { target_notification_id: string }; Returns: Json };
      my_unread_notification_count: { Args: Record<PropertyKey, never>; Returns: number };
      my_waitlist: { Args: Record<PropertyKey, never>; Returns: Json };
      my_week_numbers: { Args: Record<PropertyKey, never>; Returns: Json };
      my_writer_spotlights: {
        Args: Record<PropertyKey, never>;
        Returns: {
          answer: string;
          ends_on: string;
          reason_en: string;
          reason_ro: string;
          spotlight_id: string;
          starts_on: string;
        }[];
      };
      my_writing_days: { Args: Record<PropertyKey, never>; Returns: Json };
      my_writing_month: { Args: Record<PropertyKey, never>; Returns: Json };
      name_has_listed_word: { Args: { name: string }; Returns: boolean };
      name_is_approved: {
        Args: { name: string; name_kind: string; target_user_id: string };
        Returns: boolean;
      };
      name_language_is_open: {
        Args: {
          spoken: Omit<
            Database['public']['Tables']['name_languages']['Row'],
            Database['public']['Tables']['name_languages']['ComputedFields']
          >;
          wanted_kind: string;
        };
        Returns: boolean;
      };
      name_language_minimum: { Args: Record<PropertyKey, never>; Returns: number };
      name_language_words: {
        Args: {
          spoken: Omit<
            Database['public']['Tables']['name_languages']['Row'],
            Database['public']['Tables']['name_languages']['ComputedFields']
          >;
          wanted_language: string;
        };
        Returns: Json;
      };
      name_matching_words: { Args: { name: string }; Returns: string[] };
      name_page_is_worth_listing: {
        Args: {
          listed: Omit<
            Database['public']['Tables']['character_name_pages']['Row'],
            Database['public']['Tables']['character_name_pages']['ComputedFields']
          >;
          wanted_language: string;
        };
        Returns: boolean;
      };
      name_public_domain_tag: { Args: Record<PropertyKey, never>; Returns: number };
      name_reserved_reason: { Args: { name: string }; Returns: string };
      name_search_fold: { Args: { value: string }; Returns: string };
      name_slug: { Args: { name: string }; Returns: string };
      name_word_check: {
        Args: { name: string; name_kind: string; target_user_id: string };
        Returns: string;
      };
      name_word_fit: {
        Args: {
          folded_word: string;
          meant: Omit<
            Database['public']['Tables']['name_meaning_words']['Row'],
            Database['public']['Tables']['name_meaning_words']['ComputedFields']
          >;
          wanted_language: string;
        };
        Returns: number;
      };
      names_by_language: {
        Args: { english: string; other_names: Json; romanian: string };
        Returns: Json;
      };
      names_missing_in: {
        Args: { wanted_language: string };
        Returns: {
          english: string;
          is_waiting: boolean;
          key: string;
          kind: string;
          romanian: string;
        }[];
      };
      names_spelled_like: {
        Args: { folded_word: string; name_language: string; wanted_kind: string };
        Returns: number[];
      };
      names_that_mean: {
        Args: {
          folded_words: string[];
          name_language: string;
          wanted_kind: string;
          wanted_language: string;
        };
        Returns: number[];
      };
      needs_country_consent: { Args: { target_user_id: string }; Returns: boolean };
      needs_legal_acceptance: { Args: { target_user_id: string }; Returns: boolean };
      needs_rules_walkthrough: { Args: Record<PropertyKey, never>; Returns: boolean };
      network_ad_for_slot: {
        Args: { slot_format: Database['public']['Enums']['ad_format']; used_keys: string[] };
        Returns: Json;
      };
      network_ads_barred: { Args: { context: Json }; Returns: boolean };
      new_certificate_code: { Args: Record<PropertyKey, never>; Returns: string };
      new_chapter_audience: { Args: { target_story_id: string }; Returns: string[] };
      new_chat_people: { Args: Record<PropertyKey, never>; Returns: Json };
      newlook_cover_colour: { Args: { old_key: string }; Returns: string };
      next_chapter_json: { Args: { target_story_id: string }; Returns: Json };
      next_class_lock_at: { Args: Record<PropertyKey, never>; Returns: string };
      next_notice_reference: { Args: { notice_kind: string }; Returns: string };
      no_thanks_pause_ends: {
        Args: {
          chat: Omit<
            Database['public']['Tables']['conversations']['Row'],
            Database['public']['Tables']['conversations']['ComputedFields']
          >;
        };
        Returns: string;
      };
      normalise_invite_code: { Args: { code: string }; Returns: string };
      normalise_letters_for: {
        Args: { input_text: string; language_code: string };
        Returns: string;
      };
      normalise_pen_name: { Args: { typed_name: string }; Returns: string };
      normalise_romanian_letters: { Args: { input_text: string }; Returns: string };
      normalise_tag: { Args: { tag_name: string }; Returns: string };
      normalised_email: { Args: { email: string }; Returns: string };
      note_active_minute: { Args: { is_reading?: boolean }; Returns: Json };
      note_i_am_online: { Args: Record<PropertyKey, never>; Returns: undefined };
      note_member_hint_shown: { Args: { wanted_key: string }; Returns: undefined };
      note_safety_contact_gap: { Args: { wanted_country_code: string }; Returns: undefined };
      notification_category: {
        Args: { kind: Database['public']['Enums']['notification_kind'] };
        Returns: string;
      };
      notification_is_shown: {
        Args: {
          target: Omit<
            Database['public']['Tables']['notifications']['Row'],
            Database['public']['Tables']['notifications']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      notification_item_json: { Args: { case_id: string }; Returns: Json };
      notification_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['notifications']['Row'],
            Database['public']['Tables']['notifications']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      notification_profile_change_json: { Args: { change_id: string }; Returns: Json };
      notification_staff_change_json: { Args: { target_revision_id: string }; Returns: Json };
      notify: {
        Args: {
          about: Json;
          actor_id: string;
          group_key?: string;
          group_window?: string;
          notification_kind: Database['public']['Enums']['notification_kind'];
          recipient_id: string;
        };
        Returns: undefined;
      };
      notify_chapter_published: { Args: { payload: Json }; Returns: undefined };
      notify_comment_posted: { Args: { payload: Json }; Returns: undefined };
      notify_first_reader: {
        Args: {
          target: Omit<
            Database['public']['Tables']['first_readers']['Row'],
            Database['public']['Tables']['first_readers']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      offer_banner_now: { Args: { wanted_language: string }; Returns: string };
      offer_space_handover: { Args: { handle: string; slug: string }; Returns: Json };
      on_call_gaps: { Args: { from_time: string; to_time: string }; Returns: Json };
      on_call_now: { Args: { at_time?: string }; Returns: string };
      onboarding_is_due: { Args: { target_user_id: string }; Returns: boolean };
      onboarding_topics: {
        Args: { wanted_language: string };
        Returns: {
          name: string;
          tag_id: string;
        }[];
      };
      one_saved_view_is_valid: { Args: { saved_view: Json }; Returns: boolean };
      open_account_after_reversal: {
        Args: { reason_given: string; target_user_id: string };
        Returns: boolean;
      };
      open_age_check_ticket_of: { Args: { person_id: string }; Returns: string };
      open_age_proof_ticket: {
        Args: { is_for_birth_date?: boolean; person_id: string };
        Returns: undefined;
      };
      open_banned_copy: { Args: { token: string }; Returns: Json };
      open_campaign_slug: { Args: { wanted_slug: string }; Returns: string };
      open_data_request_parent_copy: { Args: { token: string }; Returns: Json };
      open_downvote_case: {
        Args: {
          target: Omit<
            Database['public']['Tables']['comments']['Row'],
            Database['public']['Tables']['comments']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      open_forum_post_downvote_case: {
        Args: {
          target: Omit<
            Database['public']['Tables']['forum_posts']['Row'],
            Database['public']['Tables']['forum_posts']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      open_licence_name: { Args: { licence_url: string }; Returns: string };
      open_manual_age_check_for_proof: { Args: { person_id: string }; Returns: string };
      open_picture_case: {
        Args: {
          is_match: boolean;
          picture: Omit<
            Database['public']['Tables']['picture_checks']['Row'],
            Database['public']['Tables']['picture_checks']['ComputedFields']
          >;
        };
        Returns: string;
      };
      open_picture_review_case: {
        Args: {
          picture: Omit<
            Database['public']['Tables']['picture_checks']['Row'],
            Database['public']['Tables']['picture_checks']['ComputedFields']
          >;
        };
        Returns: string;
      };
      open_story_languages: { Args: Record<PropertyKey, never>; Returns: string[] };
      order_character_names: { Args: { wanted_slug: string }; Returns: undefined };
      order_timeline_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      other_abuse_image_address_case: { Args: { target_evidence_id: string }; Returns: string };
      other_names_are_valid: { Args: { longest: number; names: Json }; Returns: boolean };
      other_safeguarding_person_exists: { Args: { person_id: string }; Returns: boolean };
      own_forum_post_for_change: {
        Args: { post_id: string };
        Returns: {
          body: string;
          created_at: string;
          deleted_at: string | null;
          edited_at: string | null;
          id: string;
          moved_from_thread_id: string | null;
          post_number: number;
          quoted_post_ids: string[];
          thread_id: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'forum_posts';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      own_rated_chapter_opens: {
        Args: { own_rating: Database['public']['Enums']['story_rating']; writer_id: string };
        Returns: boolean;
      };
      owned_space_for_change: {
        Args: { target_slug: string };
        Returns: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at: string | null;
          banner: Database['public']['Enums']['space_banner'];
          banner_picture_id: string | null;
          class_grade: number | null;
          class_points_on: boolean;
          created_at: string;
          crest_picture_id: string | null;
          deleted_at: string | null;
          description: string;
          handover_offered_at: string | null;
          handover_to_user_id: string | null;
          icon: string;
          id: string;
          joining: Database['public']['Enums']['space_joining'];
          kind: Database['public']['Enums']['space_kind'];
          locks_at: string | null;
          logo_picture_id: string | null;
          name: string;
          name_key: string;
          posting: Database['public']['Enums']['space_posting'];
          readers: Database['public']['Enums']['space_readers'];
          rules: string;
          school_name: string | null;
          slug: string;
          updated_at: string;
          user_id: string;
          welcome_note: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'spaces';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      page_ads: { Args: { context?: Json; page_key: string }; Returns: Json };
      page_language: { Args: Record<PropertyKey, never>; Returns: string };
      page_search_address_problem: { Args: { page_path: string }; Returns: string };
      page_search_override: { Args: { page_path: string }; Returns: Json };
      paired_cards: { Args: { left_out: string[]; source_story_id: string }; Returns: Json };
      paragraph_comment_counts: {
        Args: { chapter_code: string; story_slug: string };
        Returns: Json;
      };
      paragraph_comments: {
        Args: { block_number?: number; chapter_code: string; story_slug: string };
        Returns: Json;
      };
      paragraph_excerpt: {
        Args: { block_text: string; keeps_every_line: boolean };
        Returns: string;
      };
      paragraph_key_of: { Args: { block_text: string }; Returns: string };
      paragraph_now: { Args: { body: string; key: string; number: number }; Returns: number };
      parental_consent_agree: {
        Args: {
          page_language: string;
          request: Omit<
            Database['public']['Tables']['parental_consents']['Row'],
            Database['public']['Tables']['parental_consents']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      parental_consent_by_token: {
        Args: { raw_token: string };
        Returns: {
          created_at: string;
          decided_at: string | null;
          id: string;
          is_guardian_confirmed: boolean;
          language: string;
          parent_email: string;
          privacy_version_id: string | null;
          spotlight_agreed_at: string | null;
          spotlight_requested_at: string | null;
          spotlight_token_hash: string | null;
          spotlight_withdrawn_at: string | null;
          status: string;
          terms_version_id: string | null;
          token_hash: string;
          updated_at: string;
          user_id: string;
          withdrawn_at: string | null;
          withdrawn_by: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'parental_consents';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      parental_consent_deadline: { Args: { target_user_id: string }; Returns: string };
      parental_consent_erasure_due_at: { Args: { target_user_id: string }; Returns: string };
      parental_consent_is_signed: {
        Args: { payload: string; signature: string };
        Returns: boolean;
      };
      parental_consent_request: { Args: { token: string }; Returns: Json };
      parental_spotlight_request: { Args: { token: string }; Returns: Json };
      passage_discussion_allowed: {
        Args: { chapter_code: string; story_slug: string };
        Returns: boolean;
      };
      passage_reads_alone: {
        Args: { author_name: string; is_verse: boolean; passage: string; story_title: string };
        Returns: boolean;
      };
      passage_text: {
        Args: { body: string; first_block: number; last_block: number };
        Returns: string;
      };
      passage_with_lines: { Args: { keeps_every_line: boolean; words: string }; Returns: string };
      person_age: {
        Args: { birth_date: string; birth_month: number; birth_year: number; on_date: string };
        Returns: number;
      };
      person_age_band: {
        Args: {
          birth_date: string;
          birth_month: number;
          birth_year: number;
          check_result: Database['public']['Enums']['age_check_result'];
          on_date: string;
        };
        Returns: Database['public']['Enums']['age_band'];
      };
      person_time_zone: { Args: { person_id: string }; Returns: string };
      phone_message_expires_at: { Args: { target_user_id: string }; Returns: string };
      phone_message_for: { Args: { target_user_id: string }; Returns: Json };
      phone_notification_may_send: {
        Args: {
          target: Omit<
            Database['public']['Tables']['notifications']['Row'],
            Database['public']['Tables']['notifications']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      pick_character_names: {
        Args: {
          how_many: number;
          wanted_kind: string;
          wanted_letter: string;
          wanted_slug: string;
          with_meaning: boolean;
        };
        Returns: number[];
      };
      pick_classic_passage: {
        Args: { opening_only: boolean; skip_slug: string; wanted_language: string };
        Returns: Json;
      };
      pick_member_passage: { Args: { skip_slug: string; wanted_language: string }; Returns: Json };
      picture_check_is_signed: { Args: { payload: string; signature: string }; Returns: boolean };
      picture_is_visible: { Args: { bucket: string; path: string }; Returns: boolean };
      picture_item_content: { Args: { picture_id: string }; Returns: Json };
      picture_needs_person: {
        Args: {
          picture: Omit<
            Database['public']['Tables']['picture_checks']['Row'],
            Database['public']['Tables']['picture_checks']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      picture_open_alert_recipients: { Args: Record<PropertyKey, never>; Returns: string[] };
      picture_page_may_show: {
        Args: {
          picture: Omit<
            Database['public']['Tables']['picture_checks']['Row'],
            Database['public']['Tables']['picture_checks']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      picture_reader_may_see: { Args: { bucket: string; path: string }; Returns: boolean };
      picture_review_case: {
        Args: { target_case_id: string };
        Returns: {
          ban_asked_at: string | null;
          ban_asked_by_user_id: string | null;
          claimed_at: string | null;
          claimed_by_user_id: string | null;
          created_at: string;
          deadline_at: string;
          decided_at: string | null;
          decided_by_user_id: string | null;
          decision: Database['public']['Enums']['moderation_action'] | null;
          disabled_at: string | null;
          id: string;
          is_safeguarding: boolean;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          preserve_until: string | null;
          received_at: string;
          reference: string;
          report_count: number;
          reporter_under_18: boolean;
          source: Database['public']['Enums']['case_source'];
          status: Database['public']['Enums']['case_status'];
          tier: Database['public']['Enums']['case_tier'];
          top_reason: Database['public']['Enums']['report_reason'] | null;
          translated_at: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'cases';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      picture_state_json: {
        Args: {
          picture: Omit<
            Database['public']['Tables']['picture_checks']['Row'],
            Database['public']['Tables']['picture_checks']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      pinned_staff_pages_are_valid: { Args: { pinned: string[] }; Returns: boolean };
      place_chapter_on_board: {
        Args: { act_id: string; chapter_code: string; chapter_codes: string[]; confirmed: boolean };
        Returns: Json;
      };
      plan_area_names: { Args: Record<PropertyKey, never>; Returns: string[] };
      plan_areas: { Args: { plan_story_id: string }; Returns: string[] };
      plan_closing_banned_accounts: { Args: Record<PropertyKey, never>; Returns: number };
      plan_ended_banned_accounts: { Args: Record<PropertyKey, never>; Returns: number };
      plan_guard_json: { Args: { as_preview: boolean; show_from: string }; Returns: Json };
      plan_item_address: { Args: { target_item_id: string }; Returns: string };
      plan_item_area_is_public: { Args: { areas: string[]; item_kind: string }; Returns: boolean };
      plan_item_content: { Args: { target_item_id: string }; Returns: Json };
      plan_item_is_public: { Args: { target_item_id: string }; Returns: boolean };
      plan_item_row: {
        Args: { target_item_id: string };
        Returns: {
          item_is_private: boolean;
          item_kind: string;
          owner_user_id: string;
          story_id: string;
          title: string;
        }[];
      };
      plan_item_shows: {
        Args: { as_preview: boolean; item_id: string; item_is_private: boolean; show_from: string };
        Returns: boolean;
      };
      plan_story_readable: { Args: { target_story_id: string }; Returns: boolean };
      plan_text: { Args: { raw_text: string }; Returns: string };
      plans_open_since: { Args: Record<PropertyKey, never>; Returns: string };
      platform_total_database_size: { Args: Record<PropertyKey, never>; Returns: Json };
      platform_total_members: { Args: { today: string }; Returns: Json };
      platform_total_night_jobs: { Args: Record<PropertyKey, never>; Returns: Json };
      platform_total_reports_waiting: { Args: Record<PropertyKey, never>; Returns: Json };
      platform_total_works: { Args: { today: string }; Returns: Json };
      platform_totals: { Args: { question_name: string }; Returns: Json };
      platform_totals_key_matches: { Args: Record<PropertyKey, never>; Returns: boolean };
      play_cast_problem: { Args: { cast_list: Json }; Returns: string };
      police_wait_runs_until: { Args: { target_case_id: string }; Returns: string };
      popular_in_countries_with_members: { Args: Record<PropertyKey, never>; Returns: string[] };
      post_comment: {
        Args: {
          body: string;
          chapter_code: string;
          is_spoiler?: boolean;
          reply_to?: string;
          story_slug: string;
        };
        Returns: Json;
      };
      post_paragraph_comment: {
        Args: {
          block_number: number;
          body: string;
          chapter_code: string;
          is_spoiler?: boolean;
          story_slug: string;
        };
        Returns: Json;
      };
      post_passage_comment: {
        Args: {
          body: string;
          chapter_code: string;
          end_block: number;
          end_offset: number;
          is_spoiler?: boolean;
          quote: string;
          start_block: number;
          start_offset: number;
          story_slug: string;
        };
        Returns: Json;
      };
      posting_totals: {
        Args: { for_day: string };
        Returns: {
          metric: string;
          value: number;
        }[];
      };
      preview_story_plan: { Args: { story_slug: string }; Returns: Json };
      profile_activity: { Args: { wanted_handle: string; wanted_language: string }; Returns: Json };
      profile_audience_of: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: Database['public']['Enums']['profile_audience'];
      };
      profile_avatar_look: { Args: { profile_handle: string }; Returns: Json };
      profile_avatar_picture: { Args: { profile_handle: string }; Returns: Json };
      profile_avatar_recipe: { Args: { profile_handle: string }; Returns: Json };
      profile_bookshelves: { Args: { wanted_handle: string }; Returns: Json };
      profile_for_handle: {
        Args: { wanted_handle: string };
        Returns: {
          adults_may_message: boolean;
          age_check_method: Database['public']['Enums']['age_check_method'] | null;
          age_check_result: Database['public']['Enums']['age_check_result'];
          age_checked_at: string | null;
          age_country_email_due_at: string | null;
          age_email_claimed_at: string | null;
          age_warning_sent_at: string | null;
          age_warning_sent_for: string | null;
          appearance_saved_at: string | null;
          avatar_picture_id: string | null;
          avatar_recipe: Json | null;
          bio: string;
          birth_date: string | null;
          birth_month: number | null;
          birth_year: number | null;
          birthday_month: number | null;
          checks_personal_details: boolean | null;
          colour_mode: string;
          confirm_reminder_attempts: number;
          confirm_reminder_claimed_at: string | null;
          confirm_reminder_sent_at: string | null;
          consent_grace_until: string | null;
          country_chosen_at: string | null;
          country_code: string | null;
          created_at: string;
          deleted_at: string | null;
          founding_member_since: string | null;
          handle: string | null;
          handle_changed_at: string | null;
          handle_skeleton: string | null;
          handle_slug: string | null;
          headline: string;
          high_contrast: boolean;
          highest_rank_notified: Database['public']['Enums']['writer_rank'] | null;
          id: string;
          initials_colour: string;
          is_staff_account: boolean;
          last_active_at: string | null;
          legal_region_code: string;
          less_motion: boolean;
          library_visible_to: Database['public']['Enums']['library_audience'];
          locale: string;
          look: string;
          marketing_email_opt_in: boolean;
          mature_content_ok_at: string | null;
          message_emails_on: boolean | null;
          message_quiet_from: string | null;
          message_quiet_hours_on: boolean | null;
          message_quiet_until: string | null;
          messages_from: Database['public']['Enums']['message_audience'] | null;
          onboarded_at: string | null;
          pen_name: string | null;
          pen_name_changed_at: string | null;
          pro_reason: string | null;
          pro_until: string | null;
          profile_visible_to: Database['public']['Enums']['profile_audience'] | null;
          reading_languages: string[] | null;
          region_code: string | null;
          rules_walkthrough_seen_at: string | null;
          shows_in_writing_now: boolean | null;
          shows_online_status: boolean;
          shows_reader_level: boolean;
          shows_stories_in_search: boolean | null;
          signature: string | null;
          signature_picture_id: string | null;
          suggest_me: boolean | null;
          suggests_from_reading: boolean | null;
          teacher_badge_since: string | null;
          time_zone: string | null;
          updated_at: string;
          website_url: string | null;
        }[];
        SetofOptions: {
          from: '*';
          to: 'profiles';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      profile_is_open_to: {
        Args: {
          owner: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
          viewer_id: string;
        };
        Returns: boolean;
      };
      profile_is_searchable: { Args: { person_id: string }; Returns: boolean };
      profile_is_shown_to_caller: {
        Args: {
          writer: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      profile_rank: { Args: { wanted_handle: string }; Returns: Json };
      profile_reader_level: { Args: { wanted_handle: string }; Returns: Json };
      profile_recent_posts_json: {
        Args: { how_many: number; wanted_language: string; writer_id: string };
        Returns: Json;
      };
      profile_search_head: { Args: { wanted_handle: string }; Returns: Json };
      profile_signature: { Args: { wanted_handle: string }; Returns: Json };
      profile_story_cards: { Args: { is_owner: boolean; writer_id: string }; Returns: Json };
      promotion_line_now: {
        Args: { wanted_language: string; wanted_placement: string };
        Returns: string;
      };
      prompt_library_list: {
        Args: { wanted_kind: string; wanted_language: string; wanted_topic?: string };
        Returns: Json;
      };
      prompt_library_page: { Args: { wanted_language: string }; Returns: Json };
      prompt_library_sitemap_paths: {
        Args: Record<PropertyKey, never>;
        Returns: {
          changed_on: string;
          path: string;
        }[];
      };
      prompt_library_topics: { Args: { wanted_language: string }; Returns: Json };
      prompt_pick_refusal: {
        Args: { target_prompt_id: string; target_story_id: string };
        Returns: string;
      };
      prompt_stories: { Args: { page_size?: number; prompt_id: string }; Returns: Json };
      prompt_story_ids: {
        Args: { target_prompt_id: string };
        Returns: {
          story_id: string;
        }[];
      };
      prompts_page: { Args: { wanted_language?: string }; Returns: Json };
      provider_email_verified_for_link: {
        Args: { identity_data: Json; provider_name: string; target_user_id: string };
        Returns: boolean;
      };
      public_character_json: {
        Args: {
          as_preview: boolean;
          target_character: Omit<
            Database['public']['Tables']['story_characters']['Row'],
            Database['public']['Tables']['story_characters']['ComputedFields']
          >;
          with_sheet: boolean;
        };
        Returns: Json;
      };
      public_form_address_key: { Args: { email: string; form_name: string }; Returns: string };
      public_form_inbox: { Args: { email: string }; Returns: string };
      public_forum_highlights: { Args: { wanted_language?: string }; Returns: Json };
      public_notice_payload_is_signed: {
        Args: { payload: string; signature: string };
        Returns: boolean;
      };
      public_page_search_overrides: { Args: Record<PropertyKey, never>; Returns: Json };
      public_plan_bible: {
        Args: { areas: string[]; as_preview: boolean; target_story_id: string };
        Returns: Json;
      };
      public_plan_characters: {
        Args: { areas: string[]; as_preview: boolean; target_story_id: string };
        Returns: Json;
      };
      public_plan_events: {
        Args: { areas: string[]; as_preview: boolean; target_story_id: string };
        Returns: Json;
      };
      public_plan_fields: {
        Args: { areas: string[]; as_preview: boolean; target_story_id: string };
        Returns: Json;
      };
      public_plan_json: { Args: { as_preview: boolean; target_story_id: string }; Returns: Json };
      public_plan_relationships: {
        Args: { areas: string[]; as_preview: boolean; target_story_id: string };
        Returns: Json;
      };
      public_series: { Args: { series_slug: string }; Returns: Json };
      publish_chapter: {
        Args: { as_last?: boolean; chapter_code: string; tell_followers?: boolean };
        Returns: Json;
      };
      publish_class_competition: {
        Args: { results: Json; target_competition_id: string };
        Returns: Json;
      };
      publish_due_chapters: { Args: Record<PropertyKey, never>; Returns: number };
      published_guides: {
        Args: { visitor_country?: string; wanted_area?: string; wanted_language?: string };
        Returns: {
          content: Json;
          entry_key: string;
          language_code: string;
          updated_on: string;
        }[];
      };
      published_interface_text: {
        Args: { wanted_locale: string };
        Returns: {
          text: string;
          text_key: string;
        }[];
      };
      published_order: {
        Args: { chapter_codes: string[]; target_story_id: string };
        Returns: string[];
      };
      purge_abuse_image_addresses: { Args: Record<PropertyKey, never>; Returns: number };
      purge_abuse_image_evidence: { Args: Record<PropertyKey, never>; Returns: number };
      purge_class_points: { Args: Record<PropertyKey, never>; Returns: number };
      purge_closed_accounts: { Args: Record<PropertyKey, never>; Returns: number };
      purge_deleted_chapters: { Args: Record<PropertyKey, never>; Returns: number };
      purge_deleted_chats: { Args: Record<PropertyKey, never>; Returns: number };
      purge_deleted_comments: { Args: Record<PropertyKey, never>; Returns: number };
      purge_deleted_forum_posts: { Args: Record<PropertyKey, never>; Returns: number };
      purge_deleted_pictures: { Args: Record<PropertyKey, never>; Returns: number };
      purge_deleted_stories: { Args: Record<PropertyKey, never>; Returns: number };
      purge_expired_age_check_sessions: { Args: Record<PropertyKey, never>; Returns: number };
      purge_expired_exports: { Args: Record<PropertyKey, never>; Returns: number };
      purge_first_readers: { Args: Record<PropertyKey, never>; Returns: number };
      purge_kept_case_texts: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_account_staff_notes: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_age_check_attempts: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_age_proofs: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_audit_log: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_call_log: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_case_messages: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_cases: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_chapter_autosaves: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_client_errors: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_data_requests: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_moderation_records: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_notifications: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_public_notices: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_reading_minutes: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_sanctions: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_search_counts: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_staff_recent_records: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_staff_records: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_support_tickets: { Args: Record<PropertyKey, never>; Returns: number };
      purge_old_writing_days: { Args: Record<PropertyKey, never>; Returns: number };
      purge_phone_notifications: { Args: Record<PropertyKey, never>; Returns: number };
      purge_public_form_sends: { Args: Record<PropertyKey, never>; Returns: number };
      purge_rate_limit_events: { Args: Record<PropertyKey, never>; Returns: number };
      purge_records_without_case: { Args: Record<PropertyKey, never>; Returns: number };
      purge_sent_emails: { Args: Record<PropertyKey, never>; Returns: number };
      purge_story_archives: { Args: Record<PropertyKey, never>; Returns: number };
      purge_unconfirmed_accounts: { Args: Record<PropertyKey, never>; Returns: number };
      purge_unfinished_social_sign_ups: { Args: Record<PropertyKey, never>; Returns: number };
      push_worker_claim: { Args: { batch_size?: number; worker_key: string }; Returns: Json };
      push_worker_finish: {
        Args: {
          dead_address_ids: string[];
          failed_ids: string[];
          sent_ids: string[];
          worker_key: string;
        };
        Returns: undefined;
      };
      queue_appeal_outcome: {
        Args: {
          appeal: Omit<
            Database['public']['Tables']['appeals']['Row'],
            Database['public']['Tables']['appeals']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      queue_banned_deletion_letter: {
        Args: { letter_delivery: string; target_user_id: string };
        Returns: undefined;
      };
      queue_daily_digests: { Args: Record<PropertyKey, never>; Returns: number };
      queue_reversal_email: {
        Args: { target_thread_id: string; target_user_id: string };
        Returns: undefined;
      };
      quiet_hours_end_after: {
        Args: { ends: string; local_moment: string; starts: string };
        Returns: string;
      };
      quote_card_picture_file_may_go: { Args: { object_name: string }; Returns: boolean };
      quote_card_state: { Args: { chapter_code: string; story_slug: string }; Returns: Json };
      quote_still_there: {
        Args: {
          body: string;
          target: Omit<
            Database['public']['Tables']['comments']['Row'],
            Database['public']['Tables']['comments']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      quote_words: { Args: { value: string }; Returns: string };
      quoted_passage_with_lines: {
        Args: {
          chapter_body: string;
          first_block: number;
          keeps_every_line: boolean;
          last_block: number;
          quoted: string;
        };
        Returns: string;
      };
      raise_rating_for_picture: {
        Args: {
          new_rating: Database['public']['Enums']['story_rating'];
          picture: Omit<
            Database['public']['Tables']['picture_checks']['Row'],
            Database['public']['Tables']['picture_checks']['ComputedFields']
          >;
          reason_given: string;
        };
        Returns: undefined;
      };
      random_character_names: {
        Args: {
          how_many?: number;
          name_language?: string;
          name_letter?: string;
          wanted_kind: string;
          wanted_language: string;
        };
        Returns: Json;
      };
      random_initials_colour: { Args: Record<PropertyKey, never>; Returns: string };
      random_library_prompt: {
        Args: {
          but_not?: number;
          wanted_kind?: string;
          wanted_language: string;
          wanted_topic?: string;
        };
        Returns: Json;
      };
      rank_for: {
        Args: { chapter_count: number; word_count: number };
        Returns: Database['public']['Enums']['writer_rank'];
      };
      rank_of: { Args: { person_id: string }; Returns: string };
      ranking_setting: { Args: { fallback: number; setting_key: string }; Returns: number };
      rating_allows: {
        Args: { story_rating: Database['public']['Enums']['story_rating'] };
        Returns: boolean;
      };
      rating_allows_by_age: {
        Args: { story_rating: Database['public']['Enums']['story_rating'] };
        Returns: boolean;
      };
      rating_allows_person: {
        Args: { person_id: string; wanted: Database['public']['Enums']['story_rating'] };
        Returns: boolean;
      };
      rating_fits_band: {
        Args: {
          band: Database['public']['Enums']['age_band'];
          rating: Database['public']['Enums']['story_rating'];
        };
        Returns: boolean;
      };
      react_to_comment: {
        Args: { comment_id: string; wanted_kind: Database['public']['Enums']['reaction_kind'] };
        Returns: Json;
      };
      read_through_percent: { Args: { finished: number; readers: number }; Returns: number };
      readable_chapter: {
        Args: { chapter_code: string; story_slug: string };
        Returns: {
          code: string;
          created_at: string;
          deleted_at: string | null;
          draft_body: string;
          draft_layout_fields: Json | null;
          draft_saved_at: string | null;
          draft_title: string;
          draft_version: number;
          edited_at: string | null;
          first_published_at: string | null;
          id: string;
          is_last: boolean;
          is_poem: boolean;
          kind: string;
          last_published_at: string | null;
          layout: string;
          own_rating: Database['public']['Enums']['story_rating'] | null;
          poem_alignment: string;
          position: number;
          published_body: string | null;
          published_layout_fields: Json | null;
          published_title: string | null;
          published_word_count: number | null;
          scheduled_for: string | null;
          show_line_numbers: boolean;
          status: Database['public']['Enums']['chapter_status'];
          story_id: string;
          tell_followers: boolean;
          translation_of_chapter_id: string | null;
          unpublished_at: string | null;
          updated_at: string;
          user_id: string;
          word_count: number;
        }[];
        SetofOptions: {
          from: '*';
          to: 'chapters';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      readable_chapter_for: {
        Args: { chapter_code: string; story_slug: string };
        Returns: {
          code: string;
          created_at: string;
          deleted_at: string | null;
          draft_body: string;
          draft_layout_fields: Json | null;
          draft_saved_at: string | null;
          draft_title: string;
          draft_version: number;
          edited_at: string | null;
          first_published_at: string | null;
          id: string;
          is_last: boolean;
          is_poem: boolean;
          kind: string;
          last_published_at: string | null;
          layout: string;
          own_rating: Database['public']['Enums']['story_rating'] | null;
          poem_alignment: string;
          position: number;
          published_body: string | null;
          published_layout_fields: Json | null;
          published_title: string | null;
          published_word_count: number | null;
          scheduled_for: string | null;
          show_line_numbers: boolean;
          status: Database['public']['Enums']['chapter_status'];
          story_id: string;
          tell_followers: boolean;
          translation_of_chapter_id: string | null;
          unpublished_at: string | null;
          updated_at: string;
          user_id: string;
          word_count: number;
        }[];
        SetofOptions: {
          from: '*';
          to: 'chapters';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      readable_chapter_ids: {
        Args: { target_story_id: string };
        Returns: {
          chapter_id: string;
        }[];
      };
      readable_chapters_for_ranking: {
        Args: Record<PropertyKey, never>;
        Returns: {
          chapter_position: number;
          id: string;
          story_id: string;
          user_id: string;
        }[];
      };
      readable_language_editions: {
        Args: { only_story_ids?: string[] };
        Returns: {
          language_code: string;
          story_id: string;
        }[];
      };
      reader_level_counts: {
        Args: { person_id: string };
        Returns: {
          chapters_read: number;
          stories_finished: number;
        }[];
      };
      reader_level_from: {
        Args: { chapters_read: number; stories_finished: number };
        Returns: Database['public']['Enums']['reader_level'];
      };
      reader_open_story: {
        Args: { story_slug: string };
        Returns: {
          ai_disclosure: Database['public']['Enums']['ai_disclosure'];
          ai_undisclosed_labelled_at: string | null;
          blurb: string;
          card_colour: string | null;
          category_id: string;
          class_only: boolean;
          class_space_id: string | null;
          classic_author_id: string | null;
          comment_audience: string;
          comments_enabled: boolean;
          comments_paused_until: string | null;
          completion_status: Database['public']['Enums']['completion_status'];
          content_note: string;
          context_note: string | null;
          context_note_views: NonNullable<Json>;
          cover_accent: string | null;
          cover_background: string | null;
          cover_design: string | null;
          cover_hidden_at: string | null;
          cover_kind: Database['public']['Enums']['cover_kind'];
          cover_square_path: string | null;
          cover_style: Database['public']['Enums']['cover_style'];
          cover_tall_path: string | null;
          cover_title_font: Database['public']['Enums']['cover_title_font'];
          created_at: string;
          deals_with_abuse_or_coercion: boolean;
          deleted_at: string | null;
          edition_of_story_id: string | null;
          first_published_at: string | null;
          first_published_year: number | null;
          genre_slugs: string[];
          hidden_in_countries: string[];
          id: string;
          is_app_only: boolean;
          is_fan_fiction: boolean;
          is_parody: boolean;
          language_code: string;
          last_chapter_published_at: string | null;
          mature_content: boolean;
          mood_slugs: string[];
          picture_sharing_enabled: boolean;
          play_cast: NonNullable<Json>;
          quote_cards_enabled: boolean;
          rank_badge_tag_ids: string[] | null;
          rating: Database['public']['Enums']['story_rating'];
          rating_reasons: Database['public']['Enums']['story_rating_reason'][];
          set_in_countries: string[];
          slug: string;
          title: string;
          title_hidden_at: string | null;
          updated_at: string;
          user_id: string;
          visibility: Database['public']['Enums']['story_visibility'];
          writing_prompt_id: string | null;
        }[];
        SetofOptions: {
          from: '*';
          to: 'stories';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      reader_rail_ad: { Args: { context?: Json }; Returns: Json };
      reader_reached_chapter: { Args: { target_chapter_id: string }; Returns: boolean };
      reader_series_of: { Args: { target_story_id: string }; Returns: Json };
      reader_visible_story: {
        Args: { story_slug: string };
        Returns: {
          ai_disclosure: Database['public']['Enums']['ai_disclosure'];
          ai_undisclosed_labelled_at: string | null;
          blurb: string;
          card_colour: string | null;
          category_id: string;
          class_only: boolean;
          class_space_id: string | null;
          classic_author_id: string | null;
          comment_audience: string;
          comments_enabled: boolean;
          comments_paused_until: string | null;
          completion_status: Database['public']['Enums']['completion_status'];
          content_note: string;
          context_note: string | null;
          context_note_views: NonNullable<Json>;
          cover_accent: string | null;
          cover_background: string | null;
          cover_design: string | null;
          cover_hidden_at: string | null;
          cover_kind: Database['public']['Enums']['cover_kind'];
          cover_square_path: string | null;
          cover_style: Database['public']['Enums']['cover_style'];
          cover_tall_path: string | null;
          cover_title_font: Database['public']['Enums']['cover_title_font'];
          created_at: string;
          deals_with_abuse_or_coercion: boolean;
          deleted_at: string | null;
          edition_of_story_id: string | null;
          first_published_at: string | null;
          first_published_year: number | null;
          genre_slugs: string[];
          hidden_in_countries: string[];
          id: string;
          is_app_only: boolean;
          is_fan_fiction: boolean;
          is_parody: boolean;
          language_code: string;
          last_chapter_published_at: string | null;
          mature_content: boolean;
          mood_slugs: string[];
          picture_sharing_enabled: boolean;
          play_cast: NonNullable<Json>;
          quote_cards_enabled: boolean;
          rank_badge_tag_ids: string[] | null;
          rating: Database['public']['Enums']['story_rating'];
          rating_reasons: Database['public']['Enums']['story_rating_reason'][];
          set_in_countries: string[];
          slug: string;
          title: string;
          title_hidden_at: string | null;
          updated_at: string;
          user_id: string;
          visibility: Database['public']['Enums']['story_visibility'];
          writing_prompt_id: string | null;
        }[];
        SetofOptions: {
          from: '*';
          to: 'stories';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      reader_visible_story_anywhere: {
        Args: { story_slug: string };
        Returns: {
          ai_disclosure: Database['public']['Enums']['ai_disclosure'];
          ai_undisclosed_labelled_at: string | null;
          blurb: string;
          card_colour: string | null;
          category_id: string;
          class_only: boolean;
          class_space_id: string | null;
          classic_author_id: string | null;
          comment_audience: string;
          comments_enabled: boolean;
          comments_paused_until: string | null;
          completion_status: Database['public']['Enums']['completion_status'];
          content_note: string;
          context_note: string | null;
          context_note_views: NonNullable<Json>;
          cover_accent: string | null;
          cover_background: string | null;
          cover_design: string | null;
          cover_hidden_at: string | null;
          cover_kind: Database['public']['Enums']['cover_kind'];
          cover_square_path: string | null;
          cover_style: Database['public']['Enums']['cover_style'];
          cover_tall_path: string | null;
          cover_title_font: Database['public']['Enums']['cover_title_font'];
          created_at: string;
          deals_with_abuse_or_coercion: boolean;
          deleted_at: string | null;
          edition_of_story_id: string | null;
          first_published_at: string | null;
          first_published_year: number | null;
          genre_slugs: string[];
          hidden_in_countries: string[];
          id: string;
          is_app_only: boolean;
          is_fan_fiction: boolean;
          is_parody: boolean;
          language_code: string;
          last_chapter_published_at: string | null;
          mature_content: boolean;
          mood_slugs: string[];
          picture_sharing_enabled: boolean;
          play_cast: NonNullable<Json>;
          quote_cards_enabled: boolean;
          rank_badge_tag_ids: string[] | null;
          rating: Database['public']['Enums']['story_rating'];
          rating_reasons: Database['public']['Enums']['story_rating_reason'][];
          set_in_countries: string[];
          slug: string;
          title: string;
          title_hidden_at: string | null;
          updated_at: string;
          user_id: string;
          visibility: Database['public']['Enums']['story_visibility'];
          writing_prompt_id: string | null;
        }[];
        SetofOptions: {
          from: '*';
          to: 'stories';
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      reading_list: { Args: { list_id: string }; Returns: Json };
      reading_list_is_public: {
        Args: {
          target: Omit<
            Database['public']['Tables']['reading_lists']['Row'],
            Database['public']['Tables']['reading_lists']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      reading_list_is_searchable: { Args: { target_list_id: string }; Returns: boolean };
      reading_list_is_visible: {
        Args: {
          target: Omit<
            Database['public']['Tables']['reading_lists']['Row'],
            Database['public']['Tables']['reading_lists']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      reading_list_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['reading_lists']['Row'],
            Database['public']['Tables']['reading_lists']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      rebuild_story_search_documents: { Args: Record<PropertyKey, never>; Returns: number };
      receive_support_email: { Args: { payload: string; signature: string }; Returns: Json };
      recent_staff_records_are_valid: { Args: { records: Json }; Returns: boolean };
      recently_banned_ip_matches: {
        Args: { new_user_id: string };
        Returns: {
          banned_user_id: string;
        }[];
      };
      record_abuse_image_evidence: {
        Args: {
          described_by: string;
          description_text: string;
          found_by: string;
          found_case: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
          picture: Omit<
            Database['public']['Tables']['picture_checks']['Row'],
            Database['public']['Tables']['picture_checks']['ComputedFields']
          >;
        };
        Returns: string;
      };
      record_adult_work_closed: {
        Args: { before_state: Json; chapter_id: string; story_id: string; writer_id: string };
        Returns: undefined;
      };
      record_age_check_result: {
        Args: {
          method: Database['public']['Enums']['age_check_method'];
          outcome: string;
          signature: string;
          yoti_session_id: string;
        };
        Returns: Json;
      };
      record_banned_copy_check: { Args: { target_user_id: string }; Returns: string[] };
      record_chapter_moves: {
        Args: { picked_chapter_id: string; positions_before: Json; target_story_id: string };
        Returns: undefined;
      };
      record_chapter_read: {
        Args: { chapter_code: string; read_source?: string; story_slug: string };
        Returns: boolean;
      };
      record_chapter_share: {
        Args: { chapter_code: string; story_slug: string };
        Returns: boolean;
      };
      record_face_age_check: {
        Args: { estimated_age: number; signature: string; yoti_session_id: string };
        Returns: Json;
      };
      record_forum_thread_view: { Args: { thread_number: number }; Returns: boolean };
      record_passage_share: {
        Args: { chapter_code: string; first_block: number; last_block: number; story_slug: string };
        Returns: boolean;
      };
      record_picture_check: {
        Args: { payload: string; signature: string };
        Returns: Database['public']['Enums']['picture_status'];
      };
      record_picture_opened: { Args: { picture_id: string; place: string }; Returns: undefined };
      record_retention_run: {
        Args: { removed_count: number; run_job_name: string };
        Returns: undefined;
      };
      record_sections_are_valid: { Args: { sections: Json }; Returns: boolean };
      record_sign_in_failure: { Args: { email_hash: string }; Returns: string };
      record_sign_up_consent: {
        Args: { accepted_version_id: string; document_slug: string; new_user_id: string };
        Returns: undefined;
      };
      record_sign_up_ips: { Args: { new_user_id: string; token: string }; Returns: undefined };
      record_sponsor_event: { Args: { ad_key: string; event_kind: string }; Returns: undefined };
      record_support_event: {
        Args: {
          after_value: Json;
          before_value: Json;
          target_ticket_id: string;
          what_changed: string;
        };
        Returns: undefined;
      };
      redraw_link_cards_in_cover_colors: { Args: { group_size?: number }; Returns: number };
      redraw_link_cards_with_own_covers: { Args: Record<PropertyKey, never>; Returns: number };
      redraw_link_pictures_once: { Args: { kinds: string[]; not_before: string }; Returns: number };
      refresh_character_names: { Args: Record<PropertyKey, never>; Returns: undefined };
      refresh_classic_author_totals: { Args: Record<PropertyKey, never>; Returns: number };
      refresh_sitemap_rows: { Args: Record<PropertyKey, never>; Returns: number };
      refresh_story_row_entries: { Args: Record<PropertyKey, never>; Returns: number };
      refresh_story_search_document: { Args: { target_story_id: string }; Returns: undefined };
      refresh_story_search_words: { Args: { target_story_id: string }; Returns: undefined };
      refresh_waiting_story_search: { Args: { at_most?: number }; Returns: number };
      refresh_writer_rank: { Args: { person_id: string }; Returns: undefined };
      refuse_reversal_before_police: {
        Args: { outcome: string; target_case_id: string };
        Returns: undefined;
      };
      refuse_reversal_elsewhere: { Args: { standing_case_id: string }; Returns: undefined };
      register_atlas_picture: { Args: { target_path: string }; Returns: string };
      register_brand_picture: { Args: { target_path: string }; Returns: string };
      register_certificate_crest: { Args: { target_path: string }; Returns: string };
      register_chapter_embed: {
        Args: {
          embed_author_name: string;
          embed_media_path: string;
          embed_service: Database['public']['Enums']['embed_service'];
          embed_source_url: string;
          embed_title: string;
          target_chapter_id: string;
        };
        Returns: string;
      };
      register_chapter_picture: { Args: { target_path: string }; Returns: string };
      register_landing_picture: { Args: { target_path: string }; Returns: string };
      register_picture: {
        Args: {
          picture_kind: Database['public']['Enums']['picture_kind'];
          target_bucket: string;
          target_path: string;
        };
        Returns: string;
      };
      register_quote_card_picture: { Args: { target_path: string }; Returns: string };
      register_signature_picture: { Args: { target_path: string }; Returns: string };
      register_space_banner: { Args: { target_path: string }; Returns: string };
      register_space_logo: { Args: { target_path: string }; Returns: string };
      register_sponsor_creative: { Args: { target_path: string }; Returns: string };
      relationship_colours_are_valid: { Args: { colours: Json }; Returns: boolean };
      relationship_home: {
        Args: {
          from_character: Omit<
            Database['public']['Tables']['story_characters']['Row'],
            Database['public']['Tables']['story_characters']['ComputedFields']
          >;
          to_character: Omit<
            Database['public']['Tables']['story_characters']['Row'],
            Database['public']['Tables']['story_characters']['ComputedFields']
          >;
        };
        Returns: Record<string, unknown>;
      };
      relationship_json: {
        Args: {
          link: Omit<
            Database['public']['Tables']['story_character_relationships']['Row'],
            Database['public']['Tables']['story_character_relationships']['ComputedFields']
          >;
          with_note: boolean;
        };
        Returns: Json;
      };
      release_abuse_image_notice: { Args: { target_case_id: string }; Returns: boolean };
      release_due_abuse_image_notices: { Args: Record<PropertyKey, never>; Returns: number };
      release_series_book: {
        Args: { leaving_story_id: string; target_series_id: string };
        Returns: undefined;
      };
      release_series_characters: {
        Args: { leaving_story_id: string; target_series_id: string };
        Returns: Json;
      };
      release_series_entries: {
        Args: { leaving_story_id: string; target_series_id: string };
        Returns: undefined;
      };
      release_series_ideas: {
        Args: { leaving_story_id: string; target_series_id: string };
        Returns: undefined;
      };
      release_series_relationships: {
        Args: {
          id_map: Json;
          leaving_story_id: string;
          shown: Database['public']['Tables']['story_character_relationships']['Row'][];
          target_series_id: string;
        };
        Returns: undefined;
      };
      remember_place: {
        Args: {
          place_key: string;
          place_kind: Database['public']['Enums']['remembered_place_kind'];
          place_value: Json;
        };
        Returns: undefined;
      };
      remember_staff_record: {
        Args: { record_id: string; record_kind: string };
        Returns: undefined;
      };
      removal_order_log_rows: { Args: Record<PropertyKey, never>; Returns: Json[] };
      remove_character_picture: { Args: { character_id: string }; Returns: Json };
      remove_first_reader: { Args: { reader_row_id: string }; Returns: undefined };
      remove_my_quote_card_picture: { Args: Record<PropertyKey, never>; Returns: Json };
      remove_series_story: {
        Args: { series_slug: string; target_story_id: string };
        Returns: undefined;
      };
      remove_space_member: {
        Args: { handle: string; reason?: string; slug: string };
        Returns: undefined;
      };
      remove_unchanged_customisations: { Args: Record<PropertyKey, never>; Returns: number };
      removed_passage_marker: { Args: { language_code: string }; Returns: string };
      rename_bible_section: { Args: { section_id: string; section_name: string }; Returns: Json };
      rename_chapter: { Args: { chapter_code: string; title: string }; Returns: Json };
      rename_character_detail_group: {
        Args: { group_name: string; new_name: string; story_slug: string };
        Returns: Json;
      };
      rename_plan_act: {
        Args: { act_id: string; act_name: string; story_slug: string };
        Returns: Json;
      };
      rename_series: { Args: { new_name: string; series_slug: string }; Returns: undefined };
      renumber_series: { Args: { target_series_id: string }; Returns: undefined };
      renumber_story_chapters: { Args: { target_story_id: string }; Returns: undefined };
      reopen_adult_story_of: {
        Args: {
          statement: Omit<
            Database['public']['Tables']['statements_of_reasons']['Row'],
            Database['public']['Tables']['statements_of_reasons']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      replace_sent_teacher_link: { Args: { target_user_id: string }; Returns: undefined };
      reply_moderator_mail: { Args: { body: string; thread_reference: string }; Returns: boolean };
      reply_my_support_ticket: { Args: { body: string; ticket_number: number }; Returns: boolean };
      reply_to_forum_thread: {
        Args: { body: string; bump?: boolean; quoted_posts?: string[]; thread_number: number };
        Returns: Json;
      };
      repoint_book_characters: { Args: { book_id: string; id_map: Json }; Returns: undefined };
      report_class_points: {
        Args: { target_chapter_id: string; why?: string };
        Returns: undefined;
      };
      report_client_error: {
        Args: {
          app_version: string;
          browser_family: string;
          error_message: string;
          error_name: string;
          route_path: string;
        };
        Returns: string;
      };
      report_item: {
        Args: {
          copy_details?: Json;
          details?: string;
          item_reference: string;
          item_type: Database['public']['Enums']['reportable_type'];
          reason: Database['public']['Enums']['report_reason'];
        };
        Returns: {
          received_at: string;
          report_reference: string;
        }[];
      };
      report_outcome_of: {
        Args: { decision: Database['public']['Enums']['moderation_action'] };
        Returns: string;
      };
      report_pupil_class_points: {
        Args: { note?: string; pupil_handle: string; reason: string; slug: string };
        Returns: Json;
      };
      reportable_item_owner: {
        Args: { item_reference: string; item_type: Database['public']['Enums']['reportable_type'] };
        Returns: {
          item_id: string;
          owner_user_id: string;
        }[];
      };
      reportable_item_summary: {
        Args: { item_id: string; item_type: Database['public']['Enums']['reportable_type'] };
        Returns: string;
      };
      reportable_pictures: {
        Args: { item_reference: string; item_type: Database['public']['Enums']['reportable_type'] };
        Returns: {
          picture_id: string;
          picture_kind: Database['public']['Enums']['picture_kind'];
        }[];
      };
      reports_can_be_translated: { Args: Record<PropertyKey, never>; Returns: boolean };
      request_account_deletion: { Args: Record<PropertyKey, never>; Returns: Json };
      request_data_export: { Args: Record<PropertyKey, never>; Returns: Json };
      request_manual_age_check: { Args: Record<PropertyKey, never>; Returns: Json };
      request_stories_export: {
        Args: {
          chosen_chapter_ids?: string[];
          chosen_story_id?: string;
          document_format?: string;
          include_chapters?: boolean;
          include_data?: boolean;
          include_plan?: boolean;
        };
        Returns: Json;
      };
      require_account_action_allowed: {
        Args: { reason_given: string; target_user_id: string };
        Returns: undefined;
      };
      require_case_for_acting: {
        Args: { target_case_id: string };
        Returns: {
          ban_asked_at: string | null;
          ban_asked_by_user_id: string | null;
          claimed_at: string | null;
          claimed_by_user_id: string | null;
          created_at: string;
          deadline_at: string;
          decided_at: string | null;
          decided_by_user_id: string | null;
          decision: Database['public']['Enums']['moderation_action'] | null;
          disabled_at: string | null;
          id: string;
          is_safeguarding: boolean;
          item_id: string;
          item_type: Database['public']['Enums']['reportable_type'];
          preserve_until: string | null;
          received_at: string;
          reference: string;
          report_count: number;
          reporter_under_18: boolean;
          source: Database['public']['Enums']['case_source'];
          status: Database['public']['Enums']['case_status'];
          tier: Database['public']['Enums']['case_tier'];
          top_reason: Database['public']['Enums']['report_reason'] | null;
          translated_at: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'cases';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      require_classics_staff: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_comment_allowed: {
        Args: {
          caller_id: string;
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      require_compliance_staff: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_contest_staff: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_custom_role_staff: { Args: { reason_given: string }; Returns: undefined };
      require_export_caller: { Args: Record<PropertyKey, never>; Returns: string };
      require_forum_staff: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_forum_writer: { Args: Record<PropertyKey, never>; Returns: string };
      require_free_ad_slot: {
        Args: {
          first_day: string;
          last_day: string;
          leave_out_id: string;
          wanted_slot_key: string;
        };
        Returns: undefined;
      };
      require_free_story: { Args: { target_story_id: string }; Returns: undefined };
      require_guides_staff: { Args: { publishing: boolean }; Returns: undefined };
      require_landing_page_staff: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_language_safety: { Args: { language_code: string }; Returns: undefined };
      require_live_profile: { Args: Record<PropertyKey, never>; Returns: string };
      require_mail_thread_for_staff: {
        Args: { thread_reference: string };
        Returns: {
          assigned_to_user_id: string | null;
          created_at: string;
          id: string;
          last_message_at: string;
          reference: string;
          statement_id: string | null;
          status: string;
          subject: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'moderator_mail_threads';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      require_messaging_caller: { Args: Record<PropertyKey, never>; Returns: string };
      require_not_last_owner: {
        Args: { removed_role: Database['public']['Enums']['staff_role']; target_user_id: string };
        Returns: undefined;
      };
      require_picture_reviewer: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_quote_of_kept_text: {
        Args: {
          chosen_action: Database['public']['Enums']['moderation_action'];
          kept_text_id: string;
          quote: string;
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: {
          case_id: string;
          id: string;
          kept_at: string;
          report_reference: string;
          user_id: string;
          words: NonNullable<Json>;
          words_hash: string;
        };
        SetofOptions: {
          from: '*';
          to: 'case_kept_texts';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      require_role_change_allowed: {
        Args: { reason_given: string; target_user_id: string };
        Returns: undefined;
      };
      require_role_in_reach: {
        Args: { changed_role: Database['public']['Enums']['staff_role'] };
        Returns: undefined;
      };
      require_safeguarding: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_safety_contacts_staff: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_series_premium: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_settings_staff: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_space_starter: { Args: Record<PropertyKey, never>; Returns: string };
      require_sponsor_approval_ready: {
        Args: {
          campaign: Omit<
            Database['public']['Tables']['sponsor_campaigns']['Row'],
            Database['public']['Tables']['sponsor_campaigns']['ComputedFields']
          >;
          confirmed_checks: string[];
        };
        Returns: undefined;
      };
      require_sponsor_staff: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_story_restrictable_by_case: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      require_support_ticket_for_staff: {
        Args: { ticket_number: number };
        Returns: {
          assigned_to_user_id: string | null;
          category: Database['public']['Enums']['support_ticket_category'];
          channel: Database['public']['Enums']['support_ticket_channel'];
          close_reason: Database['public']['Enums']['support_ticket_close_reason'] | null;
          closed_at: string | null;
          created_at: string;
          first_replied_at: string | null;
          follow_up_of_ticket_id: string | null;
          id: string;
          is_spam: boolean;
          language: string;
          last_message_at: string;
          marked_spam_at: string | null;
          merged_into_ticket_id: string | null;
          number: number;
          priority: Database['public']['Enums']['support_ticket_priority'];
          requester_email: string | null;
          requester_user_id: string | null;
          solved_at: string | null;
          status: Database['public']['Enums']['support_ticket_status'];
          subject: string;
          tags: string[];
          updated_at: string;
        };
        SetofOptions: {
          from: '*';
          to: 'support_tickets';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      require_tag_staff: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_teacher_checks_access: { Args: Record<PropertyKey, never>; Returns: undefined };
      require_website_staff: { Args: Record<PropertyKey, never>; Returns: undefined };
      reserved_reason_of_name: { Args: { name: string }; Returns: string };
      reserved_reason_of_words: { Args: { matching_words: string[] }; Returns: string };
      restore_archived_rows: {
        Args: { archived_rows: Json; new_user_id: string; table_name: string };
        Returns: number;
      };
      restore_archived_story: { Args: { document: Json; new_user_id: string }; Returns: undefined };
      restore_chapter: { Args: { chapter_code: string }; Returns: Json };
      restore_chapter_version: {
        Args: { expected_version: number; version_id: string };
        Returns: Json;
      };
      restore_character_relationship: { Args: { removed: Json }; Returns: Json };
      restore_closing_account: {
        Args: {
          deletion: Omit<
            Database['public']['Tables']['account_deletions']['Row'],
            Database['public']['Tables']['account_deletions']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      restore_closing_accounts_forum_posts: { Args: Record<PropertyKey, never>; Returns: number };
      restore_comment: { Args: { comment_id: string }; Returns: boolean };
      restore_my_story: { Args: { story_slug: string }; Returns: Json };
      restore_story_archives_of: {
        Args: { archive_email_hash: string; closed_user_id: string; new_user_id: string };
        Returns: Json;
      };
      restore_story_event: { Args: { removed: Json; story_slug: string }; Returns: Json };
      restore_story_idea: { Args: { removed: Json; story_slug: string }; Returns: Json };
      retention_periods: {
        Args: Record<PropertyKey, never>;
        Returns: {
          amount: number;
          kind: string;
          unit: string;
        }[];
      };
      return_cleared_picture: {
        Args: { reason_given: string; target_picture_id: string };
        Returns: boolean;
      };
      return_rate_on: { Args: { for_day: string }; Returns: number };
      reusable_stories_export: {
        Args: {
          current_fingerprint: string;
          owner_id: string;
          wanted: Omit<
            Database['public']['Tables']['exports']['Row'],
            Database['public']['Tables']['exports']['ComputedFields']
          >;
        };
        Returns: {
          chapter_ids: string[] | null;
          content_fingerprint: string | null;
          created_at: string;
          data_request_id: string | null;
          display_name: string | null;
          document_format: string;
          expires_at: string | null;
          file_name: string;
          file_size: number | null;
          id: string;
          include_chapters: boolean;
          include_data: boolean;
          include_plan: boolean;
          kind: Database['public']['Enums']['export_kind'];
          ready_at: string | null;
          state: Database['public']['Enums']['export_state'];
          story_count: number | null;
          story_id: string | null;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'exports';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      reversal_email_items: {
        Args: {
          queued: Omit<
            Database['public']['Tables']['email_outbox']['Row'],
            Database['public']['Tables']['email_outbox']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      rising_writers: { Args: { page_size?: number }; Returns: Json };
      rolling_retention: { Args: { after_days: number; joined_on: string }; Returns: number };
      romania_today: { Args: Record<PropertyKey, never>; Returns: string };
      run_age_check_email_worker: { Args: Record<PropertyKey, never>; Returns: boolean };
      run_banned_account_terms: { Args: Record<PropertyKey, never>; Returns: Json };
      run_confirm_reminder_worker: { Args: Record<PropertyKey, never>; Returns: boolean };
      run_daily_metrics: { Args: Record<PropertyKey, never>; Returns: number };
      run_email_worker: { Args: Record<PropertyKey, never>; Returns: boolean };
      run_link_card_worker: { Args: Record<PropertyKey, never>; Returns: boolean };
      run_meaning_worker: { Args: Record<PropertyKey, never>; Returns: boolean };
      run_notification_jobs: { Args: Record<PropertyKey, never>; Returns: number };
      run_push_worker: { Args: Record<PropertyKey, never>; Returns: boolean };
      run_retention_jobs: { Args: Record<PropertyKey, never>; Returns: number };
      run_storage_sweep: { Args: Record<PropertyKey, never>; Returns: boolean };
      run_support_email_worker: { Args: Record<PropertyKey, never>; Returns: boolean };
      run_waitlist_alert_worker: { Args: Record<PropertyKey, never>; Returns: boolean };
      running_comment_pause: {
        Args: {
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: string;
      };
      safeguarding_evidence_target: {
        Args: { evidence_id: string };
        Returns: {
          case_id: string | null;
          case_reference: string;
          created_at: string;
          described_by_user_id: string | null;
          description: string;
          file_sha256: string | null;
          id: string;
          keep_until: string;
          legal_hold: boolean;
          legal_hold_reason: string | null;
          picture_id: string | null;
          picture_kind: Database['public']['Enums']['picture_kind'];
          police_request_name: string | null;
          police_request_reference: string | null;
          police_requested_on: string | null;
          reported_at: string;
          reversal_outcome: string | null;
          reversed_at: string | null;
          source: string;
          updated_at: string;
          uploaded_at: string;
          uploader_ip_period: string | null;
          uploader_ip_scrambled: string | null;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'abuse_image_evidence';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      safeguarding_log_actions: { Args: Record<PropertyKey, never>; Returns: string[] };
      safety_contact_values: {
        Args: {
          target: Omit<
            Database['public']['Tables']['safety_contacts']['Row'],
            Database['public']['Tables']['safety_contacts']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      safety_contacts_for: {
        Args: { wanted_country?: string };
        Returns: {
          country_code: string;
          kind: Database['public']['Enums']['safety_contact_kind'];
          label: string;
          link: string;
          opening_hours: string;
          opening_hours_ro: string;
          phone_number: string;
        }[];
      };
      sanction_end: {
        Args: { days: number; wanted_kind: Database['public']['Enums']['sanction_kind'] };
        Returns: string;
      };
      save_book_details: {
        Args: { book_id: string; details: Json; item_id: string; item_kind: string };
        Returns: undefined;
      };
      save_canva_connection: {
        Args: { access_ciphertext: string; access_expires: string; refresh_ciphertext: string };
        Returns: undefined;
      };
      save_case_message: {
        Args: {
          message_words: string;
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      save_chapter_draft: {
        Args: { body: string; chapter_code: string; expected_version: number; title: string };
        Returns: Json;
      };
      save_chapter_layout_fields: {
        Args: { chapter_code: string; expected_version: number; fields: Json };
        Returns: Json;
      };
      save_class_competition: {
        Args: { details: Json; slug: string; target_competition_id?: string };
        Returns: Json;
      };
      save_class_competition_scores: {
        Args: { pupil_handle: string; scores: Json; target_competition_id: string };
        Returns: Json;
      };
      save_criteria_template: {
        Args: { criteria: Json; target_template_id?: string; template_name: string };
        Returns: Json;
      };
      save_my_guess_game_picks: { Args: { picks: Json; story_slug: string }; Returns: Json };
      save_my_preferences: {
        Args: { read_categories: string[]; topic_tag_ids: string[]; write_categories: string[] };
        Returns: undefined;
      };
      save_my_region: { Args: { wanted_region?: string }; Returns: undefined };
      save_my_time_zone: { Args: { device_time_zone: string }; Returns: boolean };
      save_one_name: {
        Args: { key: string; kind: string; new_name: string; wanted_language: string };
        Returns: string;
      };
      save_phone_address: {
        Args: { phone_address: string; phone_platform: string };
        Returns: boolean;
      };
      save_reading_goal: {
        Args: { wanted_category_slug: string; wanted_stories_per_month: number };
        Returns: undefined;
      };
      save_reading_habit: {
        Args: {
          device_time_zone: string;
          wanted_reminder_time: string;
          wanted_reminders_on: boolean;
          wanted_target: number;
        };
        Returns: undefined;
      };
      save_reading_position: {
        Args: {
          chapter_code: string;
          device_kind: string;
          read_percent: number;
          story_slug: string;
        };
        Returns: Json;
      };
      save_reading_settings: {
        Args: {
          wanted_font: Database['public']['Enums']['reading_font'];
          wanted_line_spacing: Database['public']['Enums']['reading_line_spacing'];
          wanted_line_width: Database['public']['Enums']['reading_line_width'];
          wanted_night_by_clock?: boolean;
          wanted_night_from?: string;
          wanted_night_until?: string;
          wanted_paper: Database['public']['Enums']['reading_paper'];
          wanted_reading_ruler?: boolean;
          wanted_side_panel?: boolean;
          wanted_text_size: number;
          wanted_time_left?: string;
        };
        Returns: undefined;
      };
      save_writing_habit: {
        Args: {
          wanted_days_per_week: number;
          wanted_month_goal: number;
          wanted_shows_streak: boolean;
        };
        Returns: undefined;
      };
      saved_search_head: { Args: { list_key: string }; Returns: Json };
      saved_search_parts: {
        Args: { list_key: string };
        Returns: {
          category_slug: string;
          genre_slug: string;
          mood_slug: string;
        }[];
      };
      saved_search_paths: {
        Args: Record<PropertyKey, never>;
        Returns: {
          path: string;
        }[];
      };
      saved_search_repeats_shorter: {
        Args: { category_slug: string; genre_slug: string; mood_slug: string };
        Returns: boolean;
      };
      saved_views_are_valid: { Args: { views: Json }; Returns: boolean };
      say_no_thanks_to_request: { Args: { sender_handle: string }; Returns: Json };
      schedule_chapter: {
        Args: {
          as_last?: boolean;
          chapter_code: string;
          publish_at: string;
          tell_followers?: boolean;
        };
        Returns: Json;
      };
      scrub_error_text: { Args: { max_length: number; raw_text: string }; Returns: string };
      scrub_route_path: { Args: { raw_path: string }; Returns: string };
      search_character_names: {
        Args: {
          name_language?: string;
          typed_words: string;
          wanted_kind: string;
          wanted_language: string;
        };
        Returns: Json;
      };
      search_dictionary_for: { Args: { language_code: string }; Returns: unknown };
      search_filter_phrases_in: {
        Args: { folded_words: string[] };
        Returns: {
          filter_value: string;
          kind: string;
          start_at: number;
          word_count: number;
        }[];
      };
      search_filter_words: {
        Args: Record<PropertyKey, never>;
        Returns: {
          filter_value: string;
          kind: string;
          phrase: string;
        }[];
      };
      search_fold: { Args: { raw_text: string }; Returns: string };
      search_forum_posts: {
        Args: {
          author_handle?: string;
          forum_slug?: string;
          language_code?: string;
          skip?: number;
          sort?: string;
          term: string;
        };
        Returns: Json;
      };
      search_like_pattern: { Args: { term: string }; Returns: string };
      search_like_patterns: { Args: { term: string }; Returns: string[] };
      search_match_query: { Args: { term: string }; Returns: unknown };
      search_name_is_close: {
        Args: { folded_name: string; folded_term: string };
        Returns: boolean;
      };
      search_query: { Args: { term: string }; Returns: unknown };
      search_query_parts: { Args: { term: string }; Returns: unknown[] };
      search_snippet_source: {
        Args: { haystack: string; title: string; wanted: string };
        Returns: string;
      };
      search_spaces: { Args: { how_many?: number; skip?: number; term: string }; Returns: Json };
      search_story: { Args: { query: string; story_slug: string }; Returns: Json };
      search_suggestion: { Args: { term: string }; Returns: string };
      search_tags: {
        Args: { page_offset?: number; page_size?: number; term: string };
        Returns: Json;
      };
      search_words_of: { Args: { folded: string }; Returns: string[] };
      search_writers: {
        Args: { page_offset?: number; page_size?: number; term: string };
        Returns: Json;
      };
      searchable_stories_among: { Args: { candidate_ids: string[] }; Returns: string[] };
      send_assignment_reminders: { Args: { run_at?: string }; Returns: number };
      send_finished_thanks: { Args: { story_slug: string }; Returns: Json };
      send_first_reader_answers: {
        Args: { answers: string[]; item_id: string; read_copy_id: string };
        Returns: Json;
      };
      send_landing_reminders: { Args: Record<PropertyKey, never>; Returns: number };
      send_live_session_reminders: { Args: Record<PropertyKey, never>; Returns: number };
      send_message: { Args: { body: string; recipient_handle: string }; Returns: Json };
      send_moderator_mail: {
        Args: { body: string; statement_reference?: string; subject: string };
        Returns: Json;
      };
      send_older_banned_copies: { Args: Record<PropertyKey, never>; Returns: number };
      send_reading_reminders: { Args: Record<PropertyKey, never>; Returns: number };
      send_unused_account_notice: {
        Args: { last_used: string; target_user_id: string; which_notice: string };
        Returns: undefined;
      };
      series_atlas: { Args: { series_slug: string }; Returns: Json };
      series_follow_state: { Args: { series_slug: string }; Returns: boolean };
      series_item_book_count: { Args: { item_id: string; item_kind: string }; Returns: number };
      series_item_json: {
        Args: { item_id: string; item_kind: string; item_series_id: string };
        Returns: Json;
      };
      series_items_to_add: { Args: { story_slug: string }; Returns: Json };
      series_join_choices: { Args: { series_slug: string; story_slug: string }; Returns: Json };
      series_listed_book: { Args: { target_story_id: string }; Returns: boolean };
      series_shared_characters: { Args: { target_series_id: string }; Returns: Json };
      series_shared_json: { Args: { target_series_id: string }; Returns: Json };
      series_slug_for: { Args: { name: string }; Returns: string };
      series_suggestions: { Args: Record<PropertyKey, never>; Returns: Json };
      set_adults_may_message: { Args: { allowed: boolean }; Returns: undefined };
      set_block: { Args: { should_block: boolean; target_handle: string }; Returns: Json };
      set_chapter_character_present: {
        Args: { chapter_code: string; character_id: string; is_present: boolean };
        Returns: Json;
      };
      set_chapter_kind: { Args: { chapter_code: string; chapter_kind: string }; Returns: string };
      set_chapter_last: { Args: { chapter_code: string; is_last: boolean }; Returns: Json };
      set_chapter_layout: {
        Args: { chapter_code: string; chapter_layout: string };
        Returns: string;
      };
      set_chapter_line_numbers: { Args: { chapter_code: string; is_on: boolean }; Returns: string };
      set_chapter_order: {
        Args: { chapter_codes: string[]; moved_chapter_code?: string; story_slug: string };
        Returns: Json;
      };
      set_chapter_poem_alignment: {
        Args: { alignment: string; chapter_code: string };
        Returns: string;
      };
      set_chapter_poem_mode: { Args: { chapter_code: string; poem: boolean }; Returns: string };
      set_chapter_rating: {
        Args: { chapter_code: string; new_rating: Database['public']['Enums']['story_rating'] };
        Returns: string;
      };
      set_character_map_position: {
        Args: { character_id: string; in_story_slug?: string; x: number; y: number };
        Returns: Json;
      };
      set_character_picture: {
        Args: { character_id: string; new_picture_id: string };
        Returns: Json;
      };
      set_character_public_parts: {
        Args: { character_id: string; parts: string[] };
        Returns: Json;
      };
      set_checks_personal_details: { Args: { should_check: boolean }; Returns: undefined };
      set_class_certificate_crest: { Args: { picture_id?: string; slug: string }; Returns: Json };
      set_class_grade: { Args: { grade: number; slug: string }; Returns: Json };
      set_class_lock: { Args: { new_locks_at?: string; slug: string }; Returns: Json };
      set_class_points: { Args: { slug: string; turn_on: boolean }; Returns: Json };
      set_class_school: { Args: { school_name: string; slug: string }; Returns: Json };
      set_classic_cover_colour: {
        Args: { colour: string; target_story_id: string };
        Returns: boolean;
      };
      set_classic_download_check: {
        Args: {
          allowed: boolean;
          checked_fingerprint: string;
          confirmed?: string[];
          reason?: string;
          target_story_id: string;
        };
        Returns: undefined;
      };
      set_forum_thread_due_date: {
        Args: { due: string; target_thread_id: string };
        Returns: undefined;
      };
      set_landing_reminder: { Args: { page_slug: string; wanted: boolean }; Returns: Json };
      set_library_audience: {
        Args: { audience: Database['public']['Enums']['library_audience'] };
        Returns: undefined;
      };
      set_library_shelf: {
        Args: { story_slug: string; wanted_shelf: Database['public']['Enums']['library_shelf'] };
        Returns: Json;
      };
      set_live_session_reminder: {
        Args: { target_session: string; wanted: boolean };
        Returns: boolean;
      };
      set_marketing_email_opt_in: { Args: { wanted: boolean }; Returns: undefined };
      set_message_audience: {
        Args: { audience: Database['public']['Enums']['message_audience'] };
        Returns: undefined;
      };
      set_message_emails: {
        Args: {
          wanted_emails_on: boolean;
          wanted_from: string;
          wanted_quiet_hours_on: boolean;
          wanted_until: string;
        };
        Returns: Json;
      };
      set_my_appearance: {
        Args: {
          new_colour_mode: string;
          new_high_contrast?: boolean;
          new_less_motion?: boolean;
          new_look: string;
        };
        Returns: Json;
      };
      set_my_avatar_recipe: { Args: { recipe: Json }; Returns: Json };
      set_my_bio: { Args: { new_bio: string }; Returns: string };
      set_my_birth_date: { Args: { new_birth_date: string }; Returns: string };
      set_my_birthday: { Args: { wanted_month?: number }; Returns: Json };
      set_my_country: { Args: { country_code: string; region_code?: string }; Returns: Json };
      set_my_handle: { Args: { new_handle: string }; Returns: string };
      set_my_headline_and_website: {
        Args: { new_headline: string; new_website: string };
        Returns: Json;
      };
      set_my_initials_colour: { Args: { colour: string }; Returns: string };
      set_my_locale: { Args: { new_locale: string }; Returns: string };
      set_my_pen_name: { Args: { new_pen_name: string }; Returns: string };
      set_my_reading_languages: { Args: { wanted: string[] }; Returns: string[] };
      set_my_signature: { Args: { picture_id?: string; signature_text: string }; Returns: Json };
      set_my_story_app_only: { Args: { story_slug: string; wanted: boolean }; Returns: Json };
      set_my_story_cover_look: {
        Args: {
          story_slug: string;
          style: Database['public']['Enums']['cover_style'];
          title_font: Database['public']['Enums']['cover_title_font'];
        };
        Returns: Json;
      };
      set_my_story_genres: { Args: { story_slug: string; wanted_genres: string[] }; Returns: Json };
      set_my_story_hidden_countries: {
        Args: { countries: string[]; story_slug: string };
        Returns: Json;
      };
      set_my_story_moods: { Args: { story_slug: string; wanted_moods: string[] }; Returns: Json };
      set_my_story_set_in_countries: {
        Args: { countries: string[]; story_slug: string };
        Returns: Json;
      };
      set_my_story_visibility: {
        Args: { story_slug: string; wanted: Database['public']['Enums']['story_visibility'] };
        Returns: Json;
      };
      set_my_waitlist_interest: {
        Args: { wanted: Database['public']['Enums']['waitlist_interest'] };
        Returns: undefined;
      };
      set_notification_email: {
        Args: {
          delivery: Database['public']['Enums']['email_delivery'];
          kind: Database['public']['Enums']['notification_kind'];
        };
        Returns: undefined;
      };
      set_plan_item_privacy: { Args: { item_id: string; keep_private: boolean }; Returns: Json };
      set_plan_item_show_from: {
        Args: { chapter_code: string; in_story_slug?: string; item_id: string };
        Returns: Json;
      };
      set_profile_audience: {
        Args: { audience: Database['public']['Enums']['profile_audience'] };
        Returns: undefined;
      };
      set_rank_badge_tags: { Args: { story_slug: string; tag_names: string[] }; Returns: Json };
      set_relationship_colour: {
        Args: { category: string; colour: string; story_slug: string };
        Returns: Json;
      };
      set_series_on_reader_page: {
        Args: { is_shown: boolean; series_slug: string };
        Returns: undefined;
      };
      set_shows_in_writing_now: { Args: { should_show: boolean }; Returns: undefined };
      set_shows_online_status: { Args: { should_show: boolean }; Returns: undefined };
      set_shows_reader_level: { Args: { should_show: boolean }; Returns: undefined };
      set_shows_stories_in_search: { Args: { should_show: boolean }; Returns: undefined };
      set_space_banner_picture: { Args: { picture_id?: string; slug: string }; Returns: Json };
      set_space_logo_picture: { Args: { picture_id?: string; slug: string }; Returns: Json };
      set_space_moderator: {
        Args: {
          handle: string;
          powers: Database['public']['Enums']['space_power'][];
          slug: string;
        };
        Returns: Json;
      };
      set_space_welcome_note: { Args: { note: string; slug: string }; Returns: Json };
      set_story_cast: { Args: { cast_list: Json; story_slug: string }; Returns: string };
      set_story_class: { Args: { class_slug?: string; story_slug: string }; Returns: Json };
      set_story_family_hidden_countries: {
        Args: { countries: string[]; target_story_id: string };
        Returns: undefined;
      };
      set_story_in_reading_list: {
        Args: { is_in: boolean; list_id: string; story_slug: string };
        Returns: Json;
      };
      set_story_public_areas: { Args: { areas: string[]; story_slug: string }; Returns: Json };
      set_story_tags: {
        Args: { owner_id: string; tag_names: string[]; target_story_id: string };
        Returns: undefined;
      };
      set_suggest_me: { Args: { should_suggest: boolean }; Returns: undefined };
      set_suggests_from_reading: { Args: { should_suggest: boolean }; Returns: undefined };
      set_teacher_points: {
        Args: { new_note?: string; new_points?: number; target_id: string; target_kind: string };
        Returns: Json;
      };
      set_topic_follow: {
        Args: { should_follow: boolean; topic_key: string; topic_kind: string };
        Returns: boolean;
      };
      setting_value: { Args: { setting_key: string }; Returns: Json };
      setting_value_problem: { Args: { new_value: Json; old_value: Json }; Returns: string };
      share_options: { Args: { chapter_code: string; story_slug: string }; Returns: Json };
      share_with_first_readers: {
        Args: { chapter_code: string; people: string[]; questions: string[] };
        Returns: Json;
      };
      shareable_chapter: {
        Args: { chapter_code: string; story_slug: string };
        Returns: {
          chapter_id: string;
          quote_cards_enabled: boolean;
          writer_id: string;
        }[];
      };
      shared_block: {
        Args: {
          block_text: string;
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
          target_chapter_id: string;
        };
        Returns: Json;
      };
      shared_draft_content: { Args: { copy_id: string }; Returns: Json };
      shared_draft_people_count: {
        Args: {
          copy: Omit<
            Database['public']['Tables']['first_reader_copies']['Row'],
            Database['public']['Tables']['first_reader_copies']['ComputedFields']
          >;
        };
        Returns: number;
      };
      shortest_handle: { Args: { name: string }; Returns: number };
      show_passed_avatar: {
        Args: {
          picture: Omit<
            Database['public']['Tables']['picture_checks']['Row'],
            Database['public']['Tables']['picture_checks']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      shown_count: { Args: { total: number }; Returns: number };
      shows_in_writing_now_of: { Args: { person_id: string }; Returns: boolean };
      sign_in_pause_until: { Args: { email_hash: string }; Returns: string };
      sign_out_everywhere: { Args: { target_user_id: string }; Returns: undefined };
      sign_up_age: {
        Args: { sign_up_data: Json };
        Returns: {
          age: number;
          birth_date: string;
          birth_month: number;
          birth_year: number;
        }[];
      };
      sign_up_age_outcome: { Args: { birth_month?: number; birth_year: number }; Returns: string };
      sign_up_age_outcome_for_age: { Args: { age: number }; Returns: string };
      sign_up_birth_date: { Args: { sign_up_data: Json }; Returns: string };
      sign_up_birth_month: { Args: { birth_year: number; sign_up_data: Json }; Returns: number };
      sign_up_birth_year: { Args: { sign_up_data: Json }; Returns: number };
      sign_up_country: { Args: { sign_up_data: Json }; Returns: Json };
      sign_up_handle: { Args: { sign_up_data: Json }; Returns: string };
      sign_up_market_outcome: {
        Args: {
          birth_month?: number;
          birth_year: number;
          country_code: string;
          region_code?: string;
        };
        Returns: string;
      };
      sign_up_market_outcome_for_age: {
        Args: { age: number; country_code: string; region_code?: string };
        Returns: string;
      };
      sign_up_region: { Args: { country_code: string; region_token: string }; Returns: string };
      sign_up_rule_of: { Args: { message: string }; Returns: string };
      sign_up_waitlist_interest: {
        Args: { sign_up_data: Json };
        Returns: Database['public']['Enums']['waitlist_interest'];
      };
      sign_ups_by_age_group: { Args: Record<PropertyKey, never>; Returns: Json };
      signature_json: { Args: { person_id: string }; Returns: Json };
      signature_picture_file_may_go: { Args: { object_name: string }; Returns: boolean };
      signed_abuse_image_hash: {
        Args: { payload: string; signature: string; target_picture_id: string };
        Returns: string;
      };
      signed_up_reader_count: { Args: { for_day: string }; Returns: number };
      site_country_codes: { Args: Record<PropertyKey, never>; Returns: string[] };
      sitemap_classic_slugs: { Args: Record<PropertyKey, never>; Returns: Json };
      sitemap_entries: {
        Args: Record<PropertyKey, never>;
        Returns: {
          changed_on: string;
          path: string;
        }[];
      };
      sitemap_file: { Args: { page_number: number }; Returns: Json };
      sitemap_files: { Args: Record<PropertyKey, never>; Returns: Json };
      sitemap_guide_entries: {
        Args: Record<PropertyKey, never>;
        Returns: {
          changed_on: string;
          path: string;
        }[];
      };
      sitemap_page_size: { Args: Record<PropertyKey, never>; Returns: number };
      snapshot_story_ranks: { Args: Record<PropertyKey, never>; Returns: number };
      space_acts_as_platform: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      space_age_group_of_caller: {
        Args: Record<PropertyKey, never>;
        Returns: Database['public']['Enums']['space_age_group'];
      };
      space_age_group_of_person: {
        Args: { person_id: string };
        Returns: Database['public']['Enums']['space_age_group'];
      };
      space_banner_change_request: { Args: { slug: string }; Returns: Json };
      space_banner_file_may_go: { Args: { object_name: string }; Returns: boolean };
      space_banner_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      space_blocked_members: { Args: { slug: string }; Returns: Json };
      space_blocks_caller: { Args: { target_space_id: string }; Returns: boolean };
      space_blocks_readable: { Args: { target_space_id: string }; Returns: boolean };
      space_card_visible: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      space_for_handover_answer: {
        Args: { target_slug: string };
        Returns: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at: string | null;
          banner: Database['public']['Enums']['space_banner'];
          banner_picture_id: string | null;
          class_grade: number | null;
          class_points_on: boolean;
          created_at: string;
          crest_picture_id: string | null;
          deleted_at: string | null;
          description: string;
          handover_offered_at: string | null;
          handover_to_user_id: string | null;
          icon: string;
          id: string;
          joining: Database['public']['Enums']['space_joining'];
          kind: Database['public']['Enums']['space_kind'];
          locks_at: string | null;
          logo_picture_id: string | null;
          name: string;
          name_key: string;
          posting: Database['public']['Enums']['space_posting'];
          readers: Database['public']['Enums']['space_readers'];
          rules: string;
          school_name: string | null;
          slug: string;
          updated_at: string;
          user_id: string;
          welcome_note: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'spaces';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      space_for_power: {
        Args: { target_slug: string; wanted: Database['public']['Enums']['space_power'] };
        Returns: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at: string | null;
          banner: Database['public']['Enums']['space_banner'];
          banner_picture_id: string | null;
          class_grade: number | null;
          class_points_on: boolean;
          created_at: string;
          crest_picture_id: string | null;
          deleted_at: string | null;
          description: string;
          handover_offered_at: string | null;
          handover_to_user_id: string | null;
          icon: string;
          id: string;
          joining: Database['public']['Enums']['space_joining'];
          kind: Database['public']['Enums']['space_kind'];
          locks_at: string | null;
          logo_picture_id: string | null;
          name: string;
          name_key: string;
          posting: Database['public']['Enums']['space_posting'];
          readers: Database['public']['Enums']['space_readers'];
          rules: string;
          school_name: string | null;
          slug: string;
          updated_at: string;
          user_id: string;
          welcome_note: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'spaces';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      space_forum_id: { Args: { target_space_id: string }; Returns: string };
      space_handover_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      space_handover_refusal: {
        Args: {
          person_id: string;
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: string;
      };
      space_hide_forum_post: { Args: { post_id: string; reason: string }; Returns: undefined };
      space_is_in_class: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      space_is_locked: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      space_is_member: { Args: { target_space_id: string }; Returns: boolean };
      space_is_searchable: { Args: { target_space_id: string }; Returns: boolean };
      space_join_note_for: {
        Args: {
          request: Omit<
            Database['public']['Tables']['space_members']['Row'],
            Database['public']['Tables']['space_members']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      space_join_requests: { Args: { slug: string }; Returns: Json };
      space_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      space_latest_activity: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: string;
      };
      space_list: {
        Args: { how_many?: number; joined?: boolean; skip?: number; sort?: string };
        Returns: Json;
      };
      space_log: { Args: { skip?: number; slug: string; who?: string }; Returns: Json };
      space_may_act: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
          wanted: Database['public']['Enums']['space_power'];
        };
        Returns: boolean;
      };
      space_may_join: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      space_may_post: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      space_may_read: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      space_member_by_handle: {
        Args: { handle: string; target_space_id: string };
        Returns: {
          created_at: string;
          id: string;
          joined_at: string | null;
          moderator_invite_powers: Database['public']['Enums']['space_power'][] | null;
          moderator_invited_at: string | null;
          powers: Database['public']['Enums']['space_power'][];
          requested_at: string;
          role: Database['public']['Enums']['space_member_role'];
          space_id: string;
          status: Database['public']['Enums']['space_member_status'];
          updated_at: string;
          user_id: string;
          welcome_seen_at: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'space_members';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      space_member_list: { Args: { slug: string }; Returns: Json };
      space_membership_of_caller: {
        Args: { target_space_id: string };
        Returns: {
          created_at: string;
          id: string;
          joined_at: string | null;
          moderator_invite_powers: Database['public']['Enums']['space_power'][] | null;
          moderator_invited_at: string | null;
          powers: Database['public']['Enums']['space_power'][];
          requested_at: string;
          role: Database['public']['Enums']['space_member_role'];
          space_id: string;
          status: Database['public']['Enums']['space_member_status'];
          updated_at: string;
          user_id: string;
          welcome_seen_at: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'space_members';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      space_moderators: { Args: { slug: string }; Returns: Json };
      space_move_forum_post: {
        Args: { post_id: string; reason: string; to_thread_number: number };
        Returns: Json;
      };
      space_name_available: { Args: { name: string }; Returns: Json };
      space_name_key: { Args: { name: string }; Returns: string };
      space_of_forum: {
        Args: { target_forum_id: string };
        Returns: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at: string | null;
          banner: Database['public']['Enums']['space_banner'];
          banner_picture_id: string | null;
          class_grade: number | null;
          class_points_on: boolean;
          created_at: string;
          crest_picture_id: string | null;
          deleted_at: string | null;
          description: string;
          handover_offered_at: string | null;
          handover_to_user_id: string | null;
          icon: string;
          id: string;
          joining: Database['public']['Enums']['space_joining'];
          kind: Database['public']['Enums']['space_kind'];
          locks_at: string | null;
          logo_picture_id: string | null;
          name: string;
          name_key: string;
          posting: Database['public']['Enums']['space_posting'];
          readers: Database['public']['Enums']['space_readers'];
          rules: string;
          school_name: string | null;
          slug: string;
          updated_at: string;
          user_id: string;
          welcome_note: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'spaces';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      space_of_post: {
        Args: {
          target: Omit<
            Database['public']['Tables']['forum_posts']['Row'],
            Database['public']['Tables']['forum_posts']['ComputedFields']
          >;
        };
        Returns: {
          age_group: Database['public']['Enums']['space_age_group'];
          archived_at: string | null;
          banner: Database['public']['Enums']['space_banner'];
          banner_picture_id: string | null;
          class_grade: number | null;
          class_points_on: boolean;
          created_at: string;
          crest_picture_id: string | null;
          deleted_at: string | null;
          description: string;
          handover_offered_at: string | null;
          handover_to_user_id: string | null;
          icon: string;
          id: string;
          joining: Database['public']['Enums']['space_joining'];
          kind: Database['public']['Enums']['space_kind'];
          locks_at: string | null;
          logo_picture_id: string | null;
          name: string;
          name_key: string;
          posting: Database['public']['Enums']['space_posting'];
          readers: Database['public']['Enums']['space_readers'];
          rules: string;
          school_name: string | null;
          slug: string;
          updated_at: string;
          user_id: string;
          welcome_note: string | null;
        };
        SetofOptions: {
          from: 'forum_posts';
          to: 'spaces';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      space_page: { Args: { slug: string }; Returns: Json };
      space_picture_may_show: { Args: { target_picture_id: string }; Returns: boolean };
      space_post_for_moderation: {
        Args: { post_id: string; reason: string };
        Returns: {
          body: string;
          created_at: string;
          deleted_at: string | null;
          edited_at: string | null;
          id: string;
          moved_from_thread_id: string | null;
          post_number: number;
          quoted_post_ids: string[];
          thread_id: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'forum_posts';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      space_powers_of_caller: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: Database['public']['Enums']['space_power'][];
      };
      space_search_head: {
        Args: { wanted_slug: string; wanted_thread_number?: number };
        Returns: Json;
      };
      space_show_forum_post: { Args: { post_id: string; reason: string }; Returns: undefined };
      space_slug_for: { Args: { name: string }; Returns: string };
      space_viewer_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      sponsor_ad_for_slot: {
        Args: {
          context: Json;
          used_keys: string[];
          wanted_page_key: string;
          wanted_slot_key: string;
        };
        Returns: Json;
      };
      sponsor_campaign_from_json: {
        Args: {
          campaign: Omit<
            Database['public']['Tables']['sponsor_campaigns']['Row'],
            Database['public']['Tables']['sponsor_campaigns']['ComputedFields']
          >;
          fields: Json;
        };
        Returns: {
          alt_en: string;
          alt_ro: string;
          category_slug: string | null;
          contest_id: string | null;
          created_at: string;
          discount_code: string;
          ends_on: string | null;
          id: string;
          link_url: string;
          name: string;
          picture_id: string | null;
          placement: Database['public']['Enums']['sponsor_placement'];
          review_checks: string[];
          review_note: string;
          reviewed_at: string | null;
          reviewer_user_id: string | null;
          sponsor_id: string;
          starts_on: string | null;
          state: Database['public']['Enums']['sponsor_campaign_state'];
          submitted_at: string | null;
          target_categories: string[];
          target_languages: string[];
          target_tags: string[];
          text_en: string;
          text_ro: string;
          updated_at: string;
          user_id: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'sponsor_campaigns';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      sponsor_campaign_is_live: {
        Args: {
          campaign: Omit<
            Database['public']['Tables']['sponsor_campaigns']['Row'],
            Database['public']['Tables']['sponsor_campaigns']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      sponsor_campaign_problems: {
        Args: {
          campaign: Omit<
            Database['public']['Tables']['sponsor_campaigns']['Row'],
            Database['public']['Tables']['sponsor_campaigns']['ComputedFields']
          >;
        };
        Returns: string[];
      };
      sponsor_creative_problems: {
        Args: {
          campaign: Omit<
            Database['public']['Tables']['sponsor_campaigns']['Row'],
            Database['public']['Tables']['sponsor_campaigns']['ComputedFields']
          >;
        };
        Returns: string[];
      };
      sponsor_creative_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      sponsor_credit: { Args: { credit_key: string; credit_kind: string }; Returns: Json };
      sponsor_link_problem: { Args: { link: string }; Returns: string };
      sponsor_placement_slots: {
        Args: { placement: Database['public']['Enums']['sponsor_placement'] };
        Returns: string[];
      };
      sponsor_review_checks: { Args: Record<PropertyKey, never>; Returns: string[] };
      spotlight_consent_by_token: {
        Args: { token: string };
        Returns: {
          created_at: string;
          decided_at: string | null;
          id: string;
          is_guardian_confirmed: boolean;
          language: string;
          parent_email: string;
          privacy_version_id: string | null;
          spotlight_agreed_at: string | null;
          spotlight_requested_at: string | null;
          spotlight_token_hash: string | null;
          spotlight_withdrawn_at: string | null;
          status: string;
          terms_version_id: string | null;
          token_hash: string;
          updated_at: string;
          user_id: string;
          withdrawn_at: string | null;
          withdrawn_by: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'parental_consents';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      staff_dashboard: { Args: Record<PropertyKey, never>; Returns: Json };
      staff_default_view_areas: { Args: Record<PropertyKey, never>; Returns: string[] };
      staff_email_domain: { Args: Record<PropertyKey, never>; Returns: string };
      staff_handle_for: { Args: { email: string }; Returns: string };
      staff_house_ad_for_slot: {
        Args: { used_keys: string[]; wanted_page_key: string; wanted_slot_key: string };
        Returns: Json;
      };
      staff_may: { Args: { target_area: string; wanted_access?: string }; Returns: boolean };
      staff_opened_recently: {
        Args: { item_id: string; item_type: string; opening: string };
        Returns: boolean;
      };
      staff_permission_gaps: {
        Args: Record<PropertyKey, never>;
        Returns: Database['public']['Enums']['staff_permission'][];
      };
      staff_recent_record_label: {
        Args: { id_text: string; is_row_id: boolean; record_kind: string };
        Returns: {
          area: string;
          detail: string;
          kind: string;
          label: string;
          record_id: string;
        }[];
      };
      staff_search_accounts_of: {
        Args: { wanted: string };
        Returns: {
          area: string;
          detail: string;
          is_exact: boolean;
          kind: string;
          label: string;
          record_id: string;
        }[];
      };
      staff_search_records_of: {
        Args: { wanted: string };
        Returns: {
          area: string;
          detail: string;
          is_exact: boolean;
          kind: string;
          label: string;
          record_id: string;
        }[];
      };
      staff_session_is_current: { Args: Record<PropertyKey, never>; Returns: boolean };
      staff_session_started_at: { Args: Record<PropertyKey, never>; Returns: string };
      staff_signed_in_recently: { Args: Record<PropertyKey, never>; Returns: boolean };
      staff_today: {
        Args: Record<PropertyKey, never>;
        Returns: {
          action: string;
          deadline_at: string;
          detail: string;
          is_removal_order: boolean;
          kind: string;
          label: string;
          record_id: string;
          waiting_since: string;
        }[];
      };
      staff_today_last_closed: { Args: Record<PropertyKey, never>; Returns: string };
      start_chapter_from_kept_sketch: { Args: { story_slug: string }; Returns: Json };
      start_chapter_translation: {
        Args: { original_chapter_code: string; story_slug: string };
        Returns: Json;
      };
      start_consent_grace_for_rule: { Args: { rule_id: string }; Returns: number };
      start_conversation: {
        Args: { recipient_id: string; sender_id: string };
        Returns: {
          accepted_at: string | null;
          created_at: string;
          id: string;
          last_message_at: string;
          recipient_user_id: string;
          said_no_thanks_at: string | null;
          status: Database['public']['Enums']['conversation_status'];
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'conversations';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      start_email_support_ticket: {
        Args: {
          body: string;
          email_message_id: string;
          follow_up_of: string;
          is_automatic: boolean;
          sender: string;
          subject: string;
        };
        Returns: Json;
      };
      start_forum_thread: {
        Args: { body: string; forum_slug: string; title: string };
        Returns: Json;
      };
      start_immediate_deletion: { Args: { target_user_id: string }; Returns: string };
      start_reading_habit: { Args: { device_time_zone: string }; Returns: undefined };
      start_story_from_prompt: {
        Args: { prompt_id: string; story_slug: string };
        Returns: boolean;
      };
      started_abuse_file_delete: { Args: { target_evidence_id: string }; Returns: boolean };
      started_prompts: {
        Args: { only_weekly_now: boolean; wanted_language: string };
        Returns: Json;
      };
      statement_ground_for_case: {
        Args: {
          target: Omit<
            Database['public']['Tables']['cases']['Row'],
            Database['public']['Tables']['cases']['ComputedFields']
          >;
        };
        Returns: {
          ground: Database['public']['Enums']['statement_ground'];
          ground_key: string;
        }[];
      };
      statement_json: {
        Args: {
          target: Omit<
            Database['public']['Tables']['statements_of_reasons']['Row'],
            Database['public']['Tables']['statements_of_reasons']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      stats_chapters: {
        Args: {
          deep: boolean;
          first_day: string;
          last_day: string;
          story_ids: string[];
          writer_id: string;
        };
        Returns: Json;
      };
      stats_countries: {
        Args: { first_day: string; last_day: string; story_ids: string[] };
        Returns: Json;
      };
      stats_editions: {
        Args: { first_day: string; last_day: string; story_ids: string[] };
        Returns: Json;
      };
      stats_hours: {
        Args: { first_day: string; last_day: string; story_ids: string[] };
        Returns: Json;
      };
      stats_in_period: {
        Args: { first_day: string; happened_at: string; last_day: string };
        Returns: boolean;
      };
      stats_number: { Args: { before_total: number; now_total: number }; Returns: Json };
      stats_raw_totals: {
        Args: {
          first_day: string;
          last_day: string;
          one_story: boolean;
          story_ids: string[];
          writer_id: string;
        };
        Returns: Json;
      };
      stats_read_through: {
        Args: { first_day: string; last_day: string; target_story_id: string; writer_id: string };
        Returns: Json;
      };
      stats_saves: {
        Args: { first_day: string; last_day: string; story_ids: string[]; writer_id: string };
        Returns: Json;
      };
      stats_sources: {
        Args: { first_day: string; last_day: string; story_ids: string[] };
        Returns: Json;
      };
      stats_story_scope: { Args: { story_slug: string; writer_id: string }; Returns: Json };
      stats_totals: {
        Args: {
          deep: boolean;
          first_day: string;
          last_day: string;
          one_story: boolean;
          story_ids: string[];
          writer_id: string;
        };
        Returns: Json;
      };
      stop_first_readers: { Args: { chapter_code: string }; Returns: Json };
      stop_my_guess_game: { Args: { story_slug: string }; Returns: undefined };
      stop_reading_habit: { Args: Record<PropertyKey, never>; Returns: undefined };
      storage_files_to_sweep: {
        Args: { max_files?: number };
        Returns: {
          bucket_id: string;
          name: string;
        }[];
      };
      storage_reads_one_file: { Args: Record<PropertyKey, never>; Returns: boolean };
      stories_by_prompt: {
        Args: { prompt_ids: string[] };
        Returns: {
          prompt_id: string;
          story_id: string;
        }[];
      };
      stories_closest_in_meaning: { Args: { query_meaning: string }; Returns: string[] };
      stories_export_choice_problem: {
        Args: {
          anything_chosen: boolean;
          chosen_chapter_ids: string[];
          chosen_story_id: string;
          owner_id: string;
        };
        Returns: string;
      };
      stories_fingerprint: { Args: { chosen_story_id: string; owner_id: string }; Returns: string };
      stories_like_this: { Args: { story_slug: string }; Returns: Json };
      story_app_only_applies: { Args: { chosen: boolean }; Returns: boolean };
      story_archive_tables: { Args: Record<PropertyKey, never>; Returns: string[] };
      story_archive_wrong_tries: { Args: Record<PropertyKey, never>; Returns: number };
      story_as_shown: {
        Args: {
          target: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: {
          ai_disclosure: Database['public']['Enums']['ai_disclosure'];
          ai_undisclosed_labelled_at: string | null;
          blurb: string;
          card_colour: string | null;
          category_id: string;
          class_only: boolean;
          class_space_id: string | null;
          classic_author_id: string | null;
          comment_audience: string;
          comments_enabled: boolean;
          comments_paused_until: string | null;
          completion_status: Database['public']['Enums']['completion_status'];
          content_note: string;
          context_note: string | null;
          context_note_views: NonNullable<Json>;
          cover_accent: string | null;
          cover_background: string | null;
          cover_design: string | null;
          cover_hidden_at: string | null;
          cover_kind: Database['public']['Enums']['cover_kind'];
          cover_square_path: string | null;
          cover_style: Database['public']['Enums']['cover_style'];
          cover_tall_path: string | null;
          cover_title_font: Database['public']['Enums']['cover_title_font'];
          created_at: string;
          deals_with_abuse_or_coercion: boolean;
          deleted_at: string | null;
          edition_of_story_id: string | null;
          first_published_at: string | null;
          first_published_year: number | null;
          genre_slugs: string[];
          hidden_in_countries: string[];
          id: string;
          is_app_only: boolean;
          is_fan_fiction: boolean;
          is_parody: boolean;
          language_code: string;
          last_chapter_published_at: string | null;
          mature_content: boolean;
          mood_slugs: string[];
          picture_sharing_enabled: boolean;
          play_cast: NonNullable<Json>;
          quote_cards_enabled: boolean;
          rank_badge_tag_ids: string[] | null;
          rating: Database['public']['Enums']['story_rating'];
          rating_reasons: Database['public']['Enums']['story_rating_reason'][];
          set_in_countries: string[];
          slug: string;
          title: string;
          title_hidden_at: string | null;
          updated_at: string;
          user_id: string;
          visibility: Database['public']['Enums']['story_visibility'];
          writing_prompt_id: string | null;
        };
        SetofOptions: {
          from: 'stories';
          to: 'stories';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      story_bible: { Args: { story_slug: string }; Returns: Json };
      story_card_json: { Args: { target_story_id: string }; Returns: Json };
      story_card_writer_rank: {
        Args: {
          target_story_id: string;
          writer: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: string;
      };
      story_cast: { Args: { story_slug: string }; Returns: Json };
      story_chapter_progress: { Args: { story_slug: string }; Returns: Json };
      story_class_allows: {
        Args: { is_class_only: boolean; target_space_id: string; writer_id: string };
        Returns: boolean;
      };
      story_class_share: { Args: { story_slug: string }; Returns: Json };
      story_classic_author: { Args: { target_story_id: string }; Returns: Json };
      story_comment_total: { Args: { target_story_id: string }; Returns: number };
      story_cookbook_kind: { Args: { target_story_id: string }; Returns: string };
      story_country_signals: {
        Args: Record<PropertyKey, never>;
        Returns: {
          comments: number;
          country_code: string;
          likes: number;
          raw_reads: number;
          read_through: number;
          reads: number;
          story_id: string;
        }[];
      };
      story_cover_may_show: { Args: { target_story_id: string }; Returns: boolean };
      story_cover_picture: { Args: { story_slug: string }; Returns: Json };
      story_edition_json: {
        Args: {
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      story_editions_json: {
        Args: {
          source_chapter_id?: string;
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      story_family_ids: { Args: { target_story_id: string }; Returns: string[] };
      story_feeds_search: { Args: { target_story_id: string }; Returns: boolean };
      story_follow_state: { Args: { story_slug: string }; Returns: Json };
      story_follower_count_of: { Args: { target_story_id: string }; Returns: number };
      story_genre_name: {
        Args: { story_language: string; target_story_id: string };
        Returns: string;
      };
      story_has_adult_chapter_out: { Args: { target_story_id: string }; Returns: boolean };
      story_has_cookbook_chapter: {
        Args: { target_story_id: string; wanted: string };
        Returns: boolean;
      };
      story_has_copied_work_note: { Args: { target_story_id: string }; Returns: boolean };
      story_has_readable_chapter: { Args: { target_story_id: string }; Returns: boolean };
      story_hidden_everywhere: {
        Args: { hidden_in_countries: string[]; writer_id: string };
        Returns: boolean;
      };
      story_hidden_here: {
        Args: { hidden_in_countries: string[]; writer_id: string };
        Returns: boolean;
      };
      story_ideas: { Args: { story_slug: string }; Returns: Json };
      story_is_closed_in_app: {
        Args: { chapter_code?: string; story_slug: string };
        Returns: boolean;
      };
      story_is_searchable: { Args: { target_story_id: string }; Returns: boolean };
      story_language_choices: {
        Args: Record<PropertyKey, never>;
        Returns: {
          code: string;
          is_open: boolean;
        }[];
      };
      story_languages: { Args: { story_slug: string }; Returns: Json };
      story_languages_written_in: { Args: Record<PropertyKey, never>; Returns: string[] };
      story_last_chapter_number: { Args: { target_story_id: string }; Returns: number };
      story_last_kind_number: { Args: { target_story_id: string }; Returns: number };
      story_layout_search_text: { Args: { target_story_id: string }; Returns: string };
      story_library_state: { Args: { story_slug: string }; Returns: Json };
      story_library_total: { Args: { target_story_id: string }; Returns: number };
      story_like_state: { Args: { story_slug: string }; Returns: Json };
      story_like_state_of: { Args: { target_story_id: string }; Returns: Json };
      story_like_total: { Args: { target_story_id: string }; Returns: number };
      story_link_targets: { Args: { story_slug: string }; Returns: Json };
      story_list_genres: {
        Args: Record<PropertyKey, never>;
        Returns: {
          group_key: string;
          name_en: string;
          name_ro: string;
          names: Json;
          slug: string;
          story_count: number;
        }[];
      };
      story_list_links: {
        Args: { story_slug: string };
        Returns: {
          category_slug: string;
          genre_slug: string;
          mood_slug: string;
        }[];
      };
      story_list_moods: {
        Args: Record<PropertyKey, never>;
        Returns: {
          name_en: string;
          name_ro: string;
          names: Json;
          slug: string;
          story_count: number;
        }[];
      };
      story_list_row_extras: {
        Args: { list_kind: string; target_story_id: string };
        Returns: Json;
      };
      story_list_search_head: { Args: { list_key: string; list_kind: string }; Returns: Json };
      story_listing_allows: {
        Args: {
          list_kind: string;
          target: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      story_marketing: { Args: { story_slug: string }; Returns: Json };
      story_matches_search: {
        Args: {
          target: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
          term: string;
        };
        Returns: boolean;
      };
      story_meaning_text: { Args: { target_story_id: string }; Returns: string };
      story_missing_parts: { Args: { story_slug: string }; Returns: Json };
      story_more_signals: {
        Args: Record<PropertyKey, never>;
        Returns: {
          finish_points: number;
          follows: number;
          growth: number;
          story_id: string;
        }[];
      };
      story_names_in_romanian: { Args: { story_language: string }; Returns: boolean };
      story_needs_country: { Args: { story_slug: string }; Returns: boolean };
      story_opening_edition: { Args: { story_slug: string }; Returns: Json };
      story_page_chapters: { Args: { is_owner: boolean; target_story_id: string }; Returns: Json };
      story_passes_reader_choices: {
        Args: {
          highest_rating: Database['public']['Enums']['story_rating'];
          left_out_labels: Database['public']['Enums']['story_rating_reason'][];
          story_row_rating: Database['public']['Enums']['story_rating'];
          story_row_reasons: Database['public']['Enums']['story_rating_reason'][];
        };
        Returns: boolean;
      };
      story_plan: { Args: { story_slug: string }; Returns: Json };
      story_plan_chapters: { Args: { plan_story_id: string }; Returns: Json };
      story_plan_visibility: { Args: { story_slug: string }; Returns: Json };
      story_prompt_json: {
        Args: {
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      story_public_editions: {
        Args: {
          edition: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      story_rank_in_tag: {
        Args: { tag_name: string; target_story_id: string };
        Returns: {
          stories_in_tag: number;
          tag_rank: number;
        }[];
      };
      story_rank_place: { Args: { story_slug: string }; Returns: Json };
      story_rating_opens: {
        Args: { story_rating: Database['public']['Enums']['story_rating']; writer_id: string };
        Returns: boolean;
      };
      story_rating_reasons_from: {
        Args: { labels: Json };
        Returns: Database['public']['Enums']['story_rating_reason'][];
      };
      story_read_total: { Args: { target_story_id: string }; Returns: number };
      story_reading_lists: { Args: { story_slug: string }; Returns: Json };
      story_row_candidates: {
        Args: Record<PropertyKey, never>;
        Returns: {
          category_slug: string;
          completion_status: Database['public']['Enums']['completion_status'];
          first_edition_id: string;
          first_published_at: string;
          has_other_editions: boolean;
          hidden_in_countries: string[];
          is_classic: boolean;
          language_code: string;
          last_chapter_published_at: string;
          rating: Database['public']['Enums']['story_rating'];
          score: number;
          slug: string;
          story_created_at: string;
          story_id: string;
          writer_user_id: string;
        }[];
      };
      story_search_document: { Args: { target_story_id: string }; Returns: unknown };
      story_search_rank: {
        Args: {
          target: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
          term: string;
        };
        Returns: number;
      };
      story_search_tags: {
        Args: { story_language: string; target_story_id: string };
        Returns: Json;
      };
      story_search_text: { Args: { target_story_id: string }; Returns: string };
      story_search_texts: {
        Args: { target_story_id: string };
        Returns: {
          chapter: string;
          haystack: string;
          kind: string;
          ref: string;
          title: string;
        }[];
      };
      story_search_vector: { Args: { folded: string; language_code: string }; Returns: unknown };
      story_series_line: { Args: { story_slug: string }; Returns: Json };
      story_share_points: {
        Args: Record<PropertyKey, never>;
        Returns: {
          points: number;
          story_id: string;
        }[];
      };
      story_shares_content: {
        Args: { story_rating: Database['public']['Enums']['story_rating'] };
        Returns: boolean;
      };
      story_shares_this_week: { Args: { target_story_id: string }; Returns: number };
      story_signals: {
        Args: Record<PropertyKey, never>;
        Returns: {
          comments: number;
          likes: number;
          read_through: number;
          reads: number;
          story_id: string;
        }[];
      };
      story_slug_for: { Args: { title: string }; Returns: string };
      story_stats: {
        Args: { first_day: string; last_day: string; story_slug: string };
        Returns: Json;
      };
      story_storyline: { Args: { story_slug: string }; Returns: Json };
      story_tag_ranks: {
        Args: { story_slug: string };
        Returns: {
          is_badge: boolean;
          is_picked: boolean;
          stories_in_tag: number;
          tag_name: string;
          tag_rank: number;
        }[];
      };
      story_translation_chapters: { Args: { story_slug: string }; Returns: Json };
      story_unavailable_here: { Args: { story_slug: string }; Returns: boolean };
      story_visibility_allows: {
        Args: {
          story_visibility: Database['public']['Enums']['story_visibility'];
          writer_id: string;
        };
        Returns: boolean;
      };
      story_writer_allows_search: {
        Args: { story_classic_author_id: string; writer_id: string };
        Returns: boolean;
      };
      story_writer_name: {
        Args: { target_story_id: string; writer_handle: string; writer_pen_name: string };
        Returns: string;
      };
      storyline_chapters_json: { Args: { target_story_id: string }; Returns: Json };
      strip_combining_marks: { Args: { name: string }; Returns: string };
      submit_age_proof: { Args: { document_kind: string; object_name: string }; Returns: Json };
      submit_appeal: { Args: { explanation: string; statement_reference: string }; Returns: Json };
      submit_contact_ticket: { Args: { payload: string; signature: string }; Returns: number };
      submit_guardian_age_proof: { Args: { is_guardian: boolean; token: string }; Returns: Json };
      submit_public_notice: {
        Args: { payload: string; signature: string };
        Returns: {
          notice_reference: string;
          receipt_allowed: boolean;
          received_at: string;
        }[];
      };
      submit_teacher_proof: { Args: { proof_path: string }; Returns: Json };
      suggested_writer_card: {
        Args: { followers_gained: number; person_id: string };
        Returns: Json;
      };
      suggestion_row_size: { Args: Record<PropertyKey, never>; Returns: number };
      suggests_from_reading_of: { Args: { person_id: string }; Returns: boolean };
      suggests_me: { Args: { person_id: string }; Returns: boolean };
      support_assignee_id: { Args: { assignee_handle: string }; Returns: string };
      support_email_json: {
        Args: {
          address: string;
          queued: Omit<
            Database['public']['Tables']['support_ticket_emails']['Row'],
            Database['public']['Tables']['support_ticket_emails']['ComputedFields']
          >;
          ticket: Omit<
            Database['public']['Tables']['support_tickets']['Row'],
            Database['public']['Tables']['support_tickets']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      support_email_worker_claim: {
        Args: { batch_size?: number; worker_key: string };
        Returns: Json;
      };
      support_email_worker_mark_sent: {
        Args: { email_ids: string[]; worker_key: string };
        Returns: number;
      };
      support_first_reply_due: { Args: { arrived_at: string }; Returns: string };
      support_message_email_state: { Args: { message_id: string }; Returns: string };
      support_payload_is_signed: { Args: { payload: string; signature: string }; Returns: boolean };
      support_sender_is_spam: {
        Args: { sender: string; sender_account: string };
        Returns: boolean;
      };
      support_ticket_address: {
        Args: {
          ticket: Omit<
            Database['public']['Tables']['support_tickets']['Row'],
            Database['public']['Tables']['support_tickets']['ComputedFields']
          >;
        };
        Returns: string;
      };
      support_ticket_for_email: {
        Args: { email_sender: string; email_subject: string; thread_headers: string };
        Returns: {
          assigned_to_user_id: string | null;
          category: Database['public']['Enums']['support_ticket_category'];
          channel: Database['public']['Enums']['support_ticket_channel'];
          close_reason: Database['public']['Enums']['support_ticket_close_reason'] | null;
          closed_at: string | null;
          created_at: string;
          first_replied_at: string | null;
          follow_up_of_ticket_id: string | null;
          id: string;
          is_spam: boolean;
          language: string;
          last_message_at: string;
          marked_spam_at: string | null;
          merged_into_ticket_id: string | null;
          number: number;
          priority: Database['public']['Enums']['support_ticket_priority'];
          requester_email: string | null;
          requester_user_id: string | null;
          solved_at: string | null;
          status: Database['public']['Enums']['support_ticket_status'];
          subject: string;
          tags: string[];
          updated_at: string;
        };
        SetofOptions: {
          from: '*';
          to: 'support_tickets';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      support_ticket_history: { Args: { target_ticket_id: string }; Returns: Json };
      tag_for_name: {
        Args: { include_waiting?: boolean; preferred_language?: string; typed_name: string };
        Returns: string;
      };
      tag_link_suggestion: {
        Args: { target_tag_id: string };
        Returns: {
          suggested_genre_slug: string;
          suggested_mood_slug: string;
        }[];
      };
      tag_name_problems: { Args: { names: Json; target_tag_id: string }; Returns: string[] };
      tag_named: { Args: { taken_name: string; wanted_language: string }; Returns: string };
      tag_page_story_minimum: { Args: Record<PropertyKey, never>; Returns: number };
      take_book_details: {
        Args: { item_id: string; item_kind: string; new_home_id: string };
        Returns: Json;
      };
      take_public_form_send: {
        Args: { email: string; form_name: string; sender_key: string };
        Returns: boolean;
      };
      take_rate_limit: { Args: { action: string }; Returns: undefined };
      teacher_check_can_ask: {
        Args: {
          person: Omit<
            Database['public']['Tables']['profiles']['Row'],
            Database['public']['Tables']['profiles']['ComputedFields']
          >;
        };
        Returns: boolean;
      };
      teacher_check_is_signed: { Args: { payload: string; signature: string }; Returns: boolean };
      teacher_proof_open_allowed: { Args: { file_name: string }; Returns: boolean };
      teacher_proof_upload_allowed: { Args: { object_name: string }; Returns: boolean };
      teaser_of: { Args: { chapter_body: string; word_limit: number }; Returns: string };
      tell_class_competition_results: {
        Args: {
          competition: Omit<
            Database['public']['Tables']['class_competitions']['Row'],
            Database['public']['Tables']['class_competitions']['ComputedFields']
          >;
          space: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      tell_member_about_reversal: {
        Args: {
          reversal: Omit<
            Database['public']['Tables']['abuse_image_reversals']['Row'],
            Database['public']['Tables']['abuse_image_reversals']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      text_around_passage: { Args: { passage: string; whole_text: string }; Returns: string };
      text_placeholders: { Args: { value: string }; Returns: string[] };
      tidy_texts_by_language: { Args: { texts: Json }; Returns: Json };
      tier_hours: {
        Args: { target_tier: Database['public']['Enums']['case_tier'] };
        Returns: number;
      };
      tier_rank: {
        Args: { target_tier: Database['public']['Enums']['case_tier'] };
        Returns: number;
      };
      today_moderation_items: {
        Args: Record<PropertyKey, never>;
        Returns: {
          action: string;
          deadline_at: string;
          detail: string;
          is_removal_order: boolean;
          kind: string;
          label: string;
          record_id: string;
          waiting_since: string;
        }[];
      };
      today_notice_items: {
        Args: Record<PropertyKey, never>;
        Returns: {
          action: string;
          deadline_at: string;
          detail: string;
          is_removal_order: boolean;
          kind: string;
          label: string;
          record_id: string;
          waiting_since: string;
        }[];
      };
      today_people_items: {
        Args: Record<PropertyKey, never>;
        Returns: {
          action: string;
          deadline_at: string;
          detail: string;
          is_removal_order: boolean;
          kind: string;
          label: string;
          record_id: string;
          waiting_since: string;
        }[];
      };
      topic_follow_state: { Args: { topic_key: string; topic_kind: string }; Returns: boolean };
      topic_ids_of: {
        Args: { topic_key: string; topic_kind: string };
        Returns: {
          category_id: string;
          tag_id: string;
        }[];
      };
      topic_tags: {
        Args: { how_many?: number; topic_key: string; topic_kind: string };
        Returns: Json;
      };
      trending_tags: { Args: { how_many?: number }; Returns: Json };
      unblock_space_member: { Args: { handle: string; slug: string }; Returns: Json };
      undeleted_abuse_images: {
        Args: Record<PropertyKey, never>;
        Returns: {
          bucket: string;
          case_id: string;
          case_reference: string;
          evidence_id: string;
          path: string;
          user_id: string;
        }[];
      };
      understand_search: { Args: { term: string }; Returns: Json };
      undo_decision_for_appeal: {
        Args: {
          appeal_reference: string;
          statement: Omit<
            Database['public']['Tables']['statements_of_reasons']['Row'],
            Database['public']['Tables']['statements_of_reasons']['ComputedFields']
          >;
        };
        Returns: undefined;
      };
      unfinished_social_account: { Args: { target_user_id: string }; Returns: boolean };
      unpublish_chapter: { Args: { chapter_code: string }; Returns: Json };
      unread_message_count: { Args: Record<PropertyKey, never>; Returns: number };
      unsent_ban_reasons: { Args: { target_user_id: string }; Returns: Json };
      unsubscribe_from_emails: { Args: { unsubscribe_key: string }; Returns: boolean };
      unused_account_nudges_due: { Args: { last_used: string }; Returns: number };
      unused_account_setting: { Args: { fallback: number; setting_key: string }; Returns: number };
      unused_account_step: {
        Args: {
          closing_notice_at: string;
          last_used: string;
          notices_for: string;
          nudges_sent: number;
        };
        Returns: string;
      };
      update_bible_entry: { Args: { changes: Json; entry_id: string }; Returns: Json };
      update_chapter_plan: { Args: { changes: Json; chapter_code: string }; Returns: Json };
      update_chapter_scene: { Args: { changes: Json; scene_id: string }; Returns: Json };
      update_character_field: { Args: { changes: Json; field_id: string }; Returns: Json };
      update_marketing_detail: {
        Args: { changes: Json; detail_id: string; story_slug: string };
        Returns: Json;
      };
      update_my_story: { Args: { changes: Json; story_slug: string }; Returns: Json };
      update_published_chapter: { Args: { chapter_code: string }; Returns: Json };
      update_reading_list: {
        Args: { list_id: string; make_public?: boolean; new_name?: string };
        Returns: Json;
      };
      update_space: {
        Args: {
          banner?: Database['public']['Enums']['space_banner'];
          description: string;
          icon?: string;
          joining?: Database['public']['Enums']['space_joining'];
          name: string;
          posting?: Database['public']['Enums']['space_posting'];
          readers?: Database['public']['Enums']['space_readers'];
          rules?: string;
          slug: string;
        };
        Returns: Json;
      };
      update_story_character: {
        Args: { changes: Json; character_id: string; in_story_slug?: string };
        Returns: Json;
      };
      update_story_event: { Args: { changes: Json; event_id: string }; Returns: Json };
      update_story_idea: { Args: { changes: Json; idea_id: string }; Returns: Json };
      update_story_language: {
        Args: { blurb: string; story_slug: string; title: string };
        Returns: Json;
      };
      update_story_marketing: { Args: { changes: Json; story_slug: string }; Returns: Json };
      update_story_plan: { Args: { changes: Json; story_slug: string }; Returns: Json };
      url_path_segment: { Args: { segment: string }; Returns: string };
      use_platform_invite: { Args: { code: string; new_user_id: string }; Returns: undefined };
      use_series_item: {
        Args: { item_id: string; item_kind: string; story_slug: string };
        Returns: Json;
      };
      use_sign_up_invite: { Args: { code: string; new_user_id: string }; Returns: undefined };
      use_sign_up_invite_if_working: {
        Args: { code: string; new_user_id: string };
        Returns: boolean;
      };
      username_readings: { Args: { name: string }; Returns: string[] };
      username_skeleton: { Args: { name: string }; Returns: string };
      uses_romanian_letters: { Args: { language_code: string }; Returns: boolean };
      verified_country_token: { Args: { max_age_seconds: number; token: string }; Returns: string };
      verified_signup_country: { Args: { token: string }; Returns: string };
      verified_signup_ips: {
        Args: { token: string };
        Returns: {
          ip_period: string;
          ip_scrambled: string;
        }[];
      };
      verified_signup_region: { Args: { country_code: string; token: string }; Returns: string };
      verify_certificate: { Args: { code: string }; Returns: Json };
      viewer_country: { Args: Record<PropertyKey, never>; Returns: string };
      visible_story_by_slug: {
        Args: { story_slug: string };
        Returns: {
          story_id: string;
          writer_id: string;
        }[];
      };
      visitor_adult_gate: {
        Args: {
          chapter: Omit<
            Database['public']['Tables']['chapters']['Row'],
            Database['public']['Tables']['chapters']['ComputedFields']
          >;
          story: Omit<
            Database['public']['Tables']['stories']['Row'],
            Database['public']['Tables']['stories']['ComputedFields']
          >;
        };
        Returns: string;
      };
      visitor_may_open_rating: {
        Args: { story_rating: Database['public']['Enums']['story_rating'] };
        Returns: boolean;
      };
      visitor_said_adult: { Args: Record<PropertyKey, never>; Returns: boolean };
      visitor_said_historical: { Args: Record<PropertyKey, never>; Returns: boolean };
      visitor_said_mature: { Args: Record<PropertyKey, never>; Returns: boolean };
      vote_forum_post: { Args: { post_id: string; vote: string }; Returns: string };
      wait_minutes_until_free: { Args: { oldest_in_window: string }; Returns: number };
      waiting_abuse_image_reversal: {
        Args: { target_case_id: string };
        Returns: {
          account_opened: boolean | null;
          asked_at: string;
          asked_by_user_id: string;
          case_id: string;
          confirmed_alone: boolean;
          confirmed_at: string | null;
          confirmed_by_user_id: string | null;
          created_at: string;
          id: string;
          outcome: string;
          picture_returned: boolean;
          police_to_tell: boolean;
          police_told_by_user_id: string | null;
          police_told_on: string | null;
          police_wait_name: string | null;
          police_wait_reference: string | null;
          police_wait_until: string | null;
          reason: string;
          updated_at: string;
          user_id: string;
        };
        SetofOptions: {
          from: '*';
          to: 'abuse_image_reversals';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      waitlist_alert_worker_claim: {
        Args: { batch_size?: number; worker_key: string };
        Returns: Json;
      };
      waitlist_alert_worker_mark_sent: {
        Args: { entry_ids: string[]; worker_key: string };
        Returns: number;
      };
      waitlist_interest_matches: {
        Args: { answer: Database['public']['Enums']['waitlist_interest']; wanted: string };
        Returns: boolean;
      };
      waitlist_market_outcome: { Args: { target_user_id: string }; Returns: string };
      website_content: {
        Args: { visitor_country?: string; wanted_kind: string; wanted_language?: string };
        Returns: {
          content: Json;
          entry_key: string;
          language_code: string;
          market_code: string;
          show_from: string;
          show_until: string;
        }[];
      };
      website_link_card: {
        Args: { wanted_key?: string; wanted_kind: string; wanted_language?: string };
        Returns: Json;
      };
      website_places: {
        Args: Record<PropertyKey, never>;
        Returns: {
          country_code: string;
          languages: string[];
          listed_languages: string[];
        }[];
      };
      who_is_online: { Args: { wanted_handles: string[] }; Returns: string[] };
      with_ban_notice: { Args: { items: Json; target_user_id: string }; Returns: Json };
      with_comma_below: { Args: { value: string }; Returns: string };
      withdraw_contest_entry: { Args: { target_contest_id: string }; Returns: undefined };
      without_word_joiners: { Args: { name: string }; Returns: string };
      word_total: { Args: { any_text: string }; Returns: number };
      words_between_spaces: { Args: { words: string }; Returns: string };
      words_in_language: { Args: { texts: Json; wanted_language: string }; Returns: Json };
      words_without_edge_digits: { Args: { name: string }; Returns: string[] };
      working_days_after: { Args: { day_count: number; start_moment: string }; Returns: string };
      workspace_sign_in_holds: { Args: Record<PropertyKey, never>; Returns: boolean };
      world_language_codes: { Args: Record<PropertyKey, never>; Returns: string[] };
      write_character_name_pages: { Args: Record<PropertyKey, never>; Returns: undefined };
      write_class_certificate: {
        Args: {
          clean_programme: string;
          space: Omit<
            Database['public']['Tables']['spaces']['Row'],
            Database['public']['Tables']['spaces']['ComputedFields']
          >;
          student_id: string;
          teacher_display: string;
          wanted_look: string[];
          wanted_result: Database['public']['Enums']['certificate_result'];
        };
        Returns: string;
      };
      write_contest_certificate: {
        Args: {
          contest: Omit<
            Database['public']['Tables']['contests']['Row'],
            Database['public']['Tables']['contests']['ComputedFields']
          >;
          entry: Omit<
            Database['public']['Tables']['contest_entries']['Row'],
            Database['public']['Tables']['contest_entries']['ComputedFields']
          >;
        };
        Returns: string;
      };
      write_corrected_birth_date: {
        Args: { new_birth_date: string; reason_given: string; target_user_id: string };
        Returns: undefined;
      };
      write_forum_names: { Args: { names: Json; target_forum_id: string }; Returns: undefined };
      write_member_detail: {
        Args: { detail_name: string; new_value: string; target_user_id: string };
        Returns: undefined;
      };
      write_space_forum_names: {
        Args: { name: string; target_space_id: string };
        Returns: undefined;
      };
      writer_card_extras: { Args: { person_id: string }; Returns: Json };
      writer_chapter_insights: {
        Args: { chapter_code: string; story_slug: string };
        Returns: Json;
      };
      writer_chapter_numbers: {
        Args: { since: string; writer_id: string };
        Returns: {
          chapter_id: string;
          comments: number;
          finished: number;
          likes: number;
          readers: number;
          reads: number;
          shares: number;
        }[];
      };
      writer_dashboard: { Args: { period?: string }; Returns: Json };
      writer_dashboard_chapters: { Args: { writer_id: string }; Returns: Json };
      writer_follow_state: { Args: { wanted_handle: string }; Returns: Json };
      writer_followers_line: { Args: { range_days: number }; Returns: Json };
      writer_has_picture: {
        Args: { wanted_picture_id: string; writer_id: string };
        Returns: boolean;
      };
      writer_is_known_under_18: { Args: { writer_id: string }; Returns: boolean };
      writer_latest_comments: { Args: { writer_id: string }; Returns: Json };
      writer_live_works: {
        Args: { writer_id: string };
        Returns: {
          main_category_slug: string;
          work_count: number;
        }[];
      };
      writer_loved_lines: { Args: { target_chapter_id: string; writer_id: string }; Returns: Json };
      writer_may_give_rating: {
        Args: { wanted: Database['public']['Enums']['story_rating']; writer_id: string };
        Returns: boolean;
      };
      writer_rank_refresh_is_skipped: { Args: Record<PropertyKey, never>; Returns: boolean };
      writer_reader_stops: {
        Args: { target_chapter_id: string; writer_id: string };
        Returns: Json;
      };
      writer_spotlight_answer: {
        Args: {
          spotlight: Omit<
            Database['public']['Tables']['writer_spotlights']['Row'],
            Database['public']['Tables']['writer_spotlights']['ComputedFields']
          >;
        };
        Returns: string;
      };
      writers_hub_calls: {
        Args: Record<PropertyKey, never>;
        Returns: {
          call_id: string;
          closes_on: string;
          details_en: string;
          details_ro: string;
          is_paid: boolean;
          link_url: string;
          title_en: string;
          title_ro: string;
        }[];
      };
      writers_hub_contests: {
        Args: Record<PropertyKey, never>;
        Returns: {
          audience: Database['public']['Enums']['story_rating'];
          contest_id: string;
          cover: Json;
          cover_alt_en: string;
          cover_alt_ro: string;
          entries_close_on: string;
          entry_count: number;
          name_en: string;
          name_ro: string;
          page_slug: string;
          prize_en: string;
          prize_ro: string;
          sponsor_name: string;
          word_limit: number;
        }[];
      };
      writers_hub_learning_path: {
        Args: Record<PropertyKey, never>;
        Returns: {
          day_number: number;
          is_done: boolean;
          lesson_en: string;
          lesson_ro: string;
          task_en: string;
          task_ro: string;
          title_en: string;
          title_ro: string;
        }[];
      };
      writers_hub_prompts: {
        Args: Record<PropertyKey, never>;
        Returns: {
          ends_on: string;
          is_current: boolean;
          prompt_en: string;
          prompt_id: string;
          prompt_ro: string;
          starts_on: string;
          writer_count: number;
        }[];
      };
      writers_hub_sessions: {
        Args: Record<PropertyKey, never>;
        Returns: {
          is_reminded: boolean;
          language_code: string;
          link_url: string;
          place_en: string;
          place_ro: string;
          rating: Database['public']['Enums']['story_rating'];
          session_id: string;
          starts_at: string;
          title_en: string;
          title_ro: string;
        }[];
      };
      writers_hub_spotlight: {
        Args: Record<PropertyKey, never>;
        Returns: {
          category_slug: string;
          display_name: string;
          handle: string;
          interview_url: string;
          is_me: boolean;
          reason_en: string;
          reason_ro: string;
          story_count: number;
        }[];
      };
      writers_published_by_market: {
        Args: { for_day: string };
        Returns: {
          market: string;
          writer_count: number;
        }[];
      };
      writers_to_follow_now: { Args: Record<PropertyKey, never>; Returns: Json };
      writing_milestones_of: {
        Args: { goal: number; month_start: string; writer_id: string };
        Returns: Json;
      };
      writing_prompt_log_values: {
        Args: {
          prompt: Omit<
            Database['public']['Tables']['writing_prompts']['Row'],
            Database['public']['Tables']['writing_prompts']['ComputedFields']
          >;
        };
        Returns: Json;
      };
      writing_prompt_tags_are_valid: { Args: { tag_names: Json }; Returns: boolean };
      writing_prompt_words_are_valid: { Args: { other_words: Json }; Returns: boolean };
      writing_right_now: { Args: Record<PropertyKey, never>; Returns: Json };
      writing_run_length: { Args: { last_day: string; written: string[] }; Returns: number };
      writing_run_of: { Args: { today: string; writer_id: string }; Returns: Json };
      writing_streak: { Args: { today: string; writer_id: string }; Returns: number };
      written_language_for: { Args: { code: string }; Returns: string };
      youngest_age: {
        Args: { birth_month: number; birth_year: number; on_date: string };
        Returns: number;
      };
    };
    Enums: {
      account_status:
        | 'active'
        | 'deleted'
        | 'email_unconfirmed'
        | 'age_check_pending'
        | 'age_check_failed'
        | 'awaiting_parental_consent'
        | 'minor_not_admitted'
        | 'handle_missing'
        | 'staff_account'
        | 'legal_acceptance_required'
        | 'suspended'
        | 'banned'
        | 'waitlisted'
        | 'birth_date_missing';
      ad_format: 'wide' | 'portrait' | 'side_box' | 'list_card';
      ad_label: 'sponsored' | 'ad' | 'house';
      age_band: 'under_13' | '13_to_15' | '16_to_17' | '18_plus' | 'unknown';
      age_check_method: 'facial_estimation' | 'id_document' | 'manual';
      age_check_result: 'pending' | '13_or_over' | '18_or_over' | 'failed';
      ai_disclosure: 'no_ai' | 'ai_brainstorming' | 'partly_ai_written';
      appeal_status: 'open' | 'upheld' | 'overturned';
      audit_actor: 'person' | 'system';
      brand_asset_slot: 'logo_light' | 'logo_dark' | 'emblem_light' | 'emblem_dark';
      case_source:
        | 'report'
        | 'authority_order'
        | 'picture_check'
        | 'downvotes'
        | 'picture_review'
        | 'returning_user';
      case_status: 'open' | 'decided';
      case_tier: 'one_hour' | 'same_day' | 'two_days' | 'seven_days';
      certificate_result: 'participant' | 'finalist' | 'winner' | 'readers_choice';
      chapter_status: 'draft' | 'scheduled' | 'published';
      classic_kind: 'novel' | 'short_story' | 'fairy_tale' | 'poem' | 'play' | 'essay';
      comment_deleted_by: 'author' | 'writer';
      completion_status: 'ongoing' | 'completed';
      compliance_entry_kind: 'authority_order' | 'legal_request' | 'launch_notice';
      conversation_status: 'request' | 'accepted' | 'declined';
      cover_kind: 'automatic' | 'drawn' | 'upload';
      cover_style: 'label' | 'big_title' | 'initial' | 'picture' | 'custom';
      cover_title_font: 'reading' | 'display' | 'sans' | 'hand';
      data_request_channel: 'in_app' | 'email' | 'post';
      data_request_identity: 'not_needed' | 'not_asked' | 'asked' | 'confirmed' | 'denied';
      data_request_state: 'open' | 'closed';
      data_request_type: 'copy' | 'move' | 'correct' | 'delete' | 'other';
      email_delivery: 'instant' | 'daily' | 'off';
      embed_service: 'youtube' | 'vimeo' | 'loom' | 'spotify' | 'apple_music';
      export_kind: 'all_my_data' | 'my_stories' | 'data_request';
      export_state: 'building' | 'ready';
      forum_accent: 'plum' | 'sky' | 'blush' | 'sage' | 'gold';
      language_status: 'open' | 'ready' | 'closed';
      legal_check_status: 'not_started' | 'in_progress' | 'done';
      library_audience: 'only_me' | 'people_i_follow' | 'everyone';
      library_shelf: 'reading' | 'saved' | 'finished';
      market_status: 'open' | 'ready' | 'closed';
      message_audience: 'everyone' | 'people_i_follow' | 'nobody';
      moderated_state: 'hidden' | 'removed';
      moderation_action:
        'no_action' | 'hide' | 'remove' | 'restrict' | 'warn' | 'suspend' | 'ban' | 'public_note';
      notification_kind:
        | 'new_chapter'
        | 'comment_on_chapter'
        | 'comment_reply'
        | 'comment_reactions'
        | 'new_follower'
        | 'moderation_decision'
        | 'report_outcome'
        | 'appeal_decided'
        | 'moderator_mail_reply'
        | 'tag_rejected'
        | 'age_check_decided'
        | 'age_check_18_invite'
        | 'parental_consent_agreed'
        | 'parental_consent_withdrawn'
        | 'login_method_added'
        | 'login_method_removed'
        | 'teacher_check_decided'
        | 'teacher_badge_removed'
        | 'data_export_ready'
        | 'stories_export_ready'
        | 'reading_reminder'
        | 'story_finished'
        | 'space_join_request'
        | 'space_join_approved'
        | 'customisation_change_requested'
        | 'certificate_issued'
        | 'class_archived'
        | 'story_changed_by_staff'
        | 'data_request_confirm'
        | 'data_request_extended'
        | 'data_request_copy_ready'
        | 'picture_opened_by_staff'
        | 'landing_entries_open'
        | 'rank_reached'
        | 'space_handover_offered'
        | 'story_featured'
        | 'spotlight_consent_agreed'
        | 'spotlight_consent_withdrawn'
        | 'waitlist_admitted'
        | 'live_session_soon'
        | 'home_comment_invited'
        | 'forum_reply'
        | 'assignment_due'
        | 'account_unused_month'
        | 'account_unused_week'
        | 'account_unused_nudge'
        | 'account_unused_closed'
        | 'class_competition_won'
        | 'class_competition_results'
        | 'class_readers_choice'
        | 'comments_resumed'
        | 'story_completed'
        | 'space_moderator_invited'
        | 'profile_changed_by_staff'
        | 'series_new_book'
        | 'first_reader_invited'
        | 'first_reader_answered'
        | 'team_message';
      picture_kind:
        | 'cover'
        | 'avatar'
        | 'chapter_picture'
        | 'drawing'
        | 'quote_card'
        | 'space_banner'
        | 'atlas_image'
        | 'signature_picture'
        | 'landing_picture'
        | 'sponsor_creative'
        | 'brand_asset'
        | 'space_logo'
        | 'certificate_crest';
      picture_status: 'pending' | 'passed' | 'held' | 'approved' | 'removed';
      profile_audience: 'everyone' | 'members' | 'people_i_follow';
      reaction_kind: 'heart' | 'fire' | 'laugh' | 'wow' | 'sad' | 'star';
      reader_level: 'new_reader' | 'reader' | 'bookworm' | 'story_devourer';
      reading_font: 'sans' | 'serif' | 'dyslexia_friendly' | 'atkinson_hyperlegible';
      reading_line_spacing: 'compact' | 'normal' | 'wide';
      reading_line_width: 'narrow' | 'medium' | 'wide';
      reading_paper: 'white' | 'sepia' | 'grey' | 'black';
      remembered_place_kind: 'story_edition' | 'atlas_section' | 'write_caret' | 'atlas_hint';
      report_reason:
        | 'illegal_content'
        | 'harassment'
        | 'insults'
        | 'self_harm'
        | 'child_sexual_content'
        | 'threat_to_minor'
        | 'terrorism'
        | 'hate'
        | 'spam'
        | 'copyright'
        | 'copied_published_work'
        | 'undisclosed_ai'
        | 'other';
      reportable_type:
        | 'profile'
        | 'story'
        | 'chapter'
        | 'comment'
        | 'picture'
        | 'embed'
        | 'atlas_item'
        | 'message'
        | 'forum_thread'
        | 'forum_post'
        | 'space'
        | 'space_join_note'
        | 'reading_list'
        | 'class_point_note'
        | 'class_teacher_note'
        | 'class_competition'
        | 'story_series'
        | 'shared_draft'
        | 'first_reader_answer';
      revision_reason: 'published' | 'edited' | 'restored' | 'autosave';
      safety_contact_kind:
        | 'emergency'
        | 'child_helpline'
        | 'csam_hotline'
        | 'crisis_youth'
        | 'police_online_child'
        | 'regulator';
      sanction_kind: 'warning' | 'suspension' | 'ban' | 'reporting_pause';
      space_age_group: 'under_16' | '16_plus';
      space_banner:
        | 'plum'
        | 'night'
        | 'forest'
        | 'gold'
        | 'cobalt'
        | 'ember'
        | 'rose'
        | 'teal'
        | 'berry'
        | 'ink'
        | 'lilac'
        | 'sky_mist'
        | 'peach'
        | 'mint'
        | 'butter'
        | 'blush';
      space_joining: 'approve' | 'open';
      space_kind: 'open' | 'class';
      space_member_role: 'owner' | 'member' | 'moderator';
      space_member_status: 'pending' | 'active';
      space_posting: 'anyone' | 'members';
      space_power: 'posts' | 'members' | 'settings' | 'mail';
      space_readers: 'members' | 'everybody';
      sponsor_campaign_state: 'draft' | 'in_review' | 'approved' | 'sent_back' | 'ended';
      sponsor_placement:
        | 'chapter_banner'
        | 'list_banner'
        | 'discover_banner'
        | 'category'
        | 'contest'
        | 'featured_slot';
      staff_permission: 'safeguarding' | 'teacher_checks' | 'on_call' | 'picture_review';
      staff_role: 'owner' | 'admin' | 'moderator' | 'support' | 'content_editor';
      statement_action:
        | 'hide'
        | 'remove'
        | 'restrict'
        | 'warn'
        | 'suspend'
        | 'ban'
        | 'public_note'
        | 'reporting_pause'
        | 'rating_raised'
        | 'ai_label_added'
        | 'title_hidden'
        | 'cover_hidden'
        | 'contest_disqualified';
      statement_ground: 'terms' | 'law';
      story_rating: 'all_ages' | '13_plus' | '16_plus' | '18_plus';
      story_rating_reason:
        | 'sexual_content'
        | 'nudity'
        | 'graphic_violence'
        | 'strong_language'
        | 'drugs'
        | 'self_harm'
        | 'dark_themes';
      story_visibility: 'public' | 'unlisted' | 'private';
      support_message_kind: 'from_requester' | 'staff_reply' | 'internal_note';
      support_ticket_category:
        | 'account'
        | 'writing'
        | 'reading'
        | 'safety_question'
        | 'school_or_university'
        | 'bug'
        | 'other';
      support_ticket_channel: 'email' | 'contact_form' | 'in_app';
      support_ticket_close_reason: 'solved' | 'no_answer' | 'duplicate' | 'cannot_help';
      support_ticket_priority: 'low' | 'normal' | 'high' | 'urgent';
      support_ticket_status: 'new' | 'open' | 'pending_on_user' | 'on_hold' | 'solved' | 'closed';
      tag_status: 'waiting' | 'approved' | 'rejected';
      waitlist_interest: 'write' | 'read' | 'both';
      writer_rank: 'new_writer' | 'writer' | 'storyteller' | 'novelist';
    };
    CompositeTypes: {
      age_warning: {
        kind: string | null;
        deadline: string | null;
      };
      audit_log_row: {
        id: string | null;
        created_at: string | null;
        staff_handle: string | null;
        action: string | null;
        target_type: string | null;
        target_id: string | null;
        target_handle: string | null;
        target_user_id_short: string | null;
        reason: string | null;
        before_values: Json | null;
        after_values: Json | null;
        actor: Database['public']['Enums']['audit_actor'] | null;
        actor_user_id_short: string | null;
      };
      moderation_queue_row: {
        id: string | null;
        reference: string | null;
        source: Database['public']['Enums']['case_source'] | null;
        tier: Database['public']['Enums']['case_tier'] | null;
        status: Database['public']['Enums']['case_status'] | null;
        item_type: Database['public']['Enums']['reportable_type'] | null;
        item_id: string | null;
        item_summary: string | null;
        reported_handle: string | null;
        reported_age_band: Database['public']['Enums']['age_band'] | null;
        top_reason: Database['public']['Enums']['report_reason'] | null;
        report_count: number | null;
        reporter_under_18: boolean | null;
        is_safeguarding: boolean | null;
        received_at: string | null;
        deadline_at: string | null;
        decision: Database['public']['Enums']['moderation_action'] | null;
        decided_at: string | null;
        decided_by_handle: string | null;
        reported_user_id: string | null;
        claimed_by_handle: string | null;
        claimed_at: string | null;
        claimed_by_me: boolean | null;
      };
    };
  };
};

type DatabaseWithoutInternals = Omit<Database, '__InternalSupabase'>;

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, 'public'>];

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema['Tables'] & DefaultSchema['Views'])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables'] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Views'])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables'] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Views'])[TableName] extends {
      Row: infer R;
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema['Tables'] & DefaultSchema['Views'])
    ? (DefaultSchema['Tables'] & DefaultSchema['Views'])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R;
      }
      ? R
      : never
    : never;

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    keyof DefaultSchema['Tables'] | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables']
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables'][TableName] extends {
      Insert: infer I;
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema['Tables']
    ? DefaultSchema['Tables'][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I;
      }
      ? I
      : never
    : never;

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    keyof DefaultSchema['Tables'] | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables']
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables'][TableName] extends {
      Update: infer U;
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema['Tables']
    ? DefaultSchema['Tables'][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U;
      }
      ? U
      : never
    : never;

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    keyof DefaultSchema['Enums'] | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions['schema']]['Enums']
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions['schema']]['Enums'][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema['Enums']
    ? DefaultSchema['Enums'][DefaultSchemaEnumNameOrOptions]
    : never;

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    keyof DefaultSchema['CompositeTypes'] | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions['schema']]['CompositeTypes']
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions['schema']]['CompositeTypes'][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema['CompositeTypes']
    ? DefaultSchema['CompositeTypes'][PublicCompositeTypeNameOrOptions]
    : never;

export const Constants = {
  public: {
    Enums: {
      account_status: [
        'active',
        'deleted',
        'email_unconfirmed',
        'age_check_pending',
        'age_check_failed',
        'awaiting_parental_consent',
        'minor_not_admitted',
        'handle_missing',
        'staff_account',
        'legal_acceptance_required',
        'suspended',
        'banned',
        'waitlisted',
        'birth_date_missing',
      ],
      ad_format: ['wide', 'portrait', 'side_box', 'list_card'],
      ad_label: ['sponsored', 'ad', 'house'],
      age_band: ['under_13', '13_to_15', '16_to_17', '18_plus', 'unknown'],
      age_check_method: ['facial_estimation', 'id_document', 'manual'],
      age_check_result: ['pending', '13_or_over', '18_or_over', 'failed'],
      ai_disclosure: ['no_ai', 'ai_brainstorming', 'partly_ai_written'],
      appeal_status: ['open', 'upheld', 'overturned'],
      audit_actor: ['person', 'system'],
      brand_asset_slot: ['logo_light', 'logo_dark', 'emblem_light', 'emblem_dark'],
      case_source: [
        'report',
        'authority_order',
        'picture_check',
        'downvotes',
        'picture_review',
        'returning_user',
      ],
      case_status: ['open', 'decided'],
      case_tier: ['one_hour', 'same_day', 'two_days', 'seven_days'],
      certificate_result: ['participant', 'finalist', 'winner', 'readers_choice'],
      chapter_status: ['draft', 'scheduled', 'published'],
      classic_kind: ['novel', 'short_story', 'fairy_tale', 'poem', 'play', 'essay'],
      comment_deleted_by: ['author', 'writer'],
      completion_status: ['ongoing', 'completed'],
      compliance_entry_kind: ['authority_order', 'legal_request', 'launch_notice'],
      conversation_status: ['request', 'accepted', 'declined'],
      cover_kind: ['automatic', 'drawn', 'upload'],
      cover_style: ['label', 'big_title', 'initial', 'picture', 'custom'],
      cover_title_font: ['reading', 'display', 'sans', 'hand'],
      data_request_channel: ['in_app', 'email', 'post'],
      data_request_identity: ['not_needed', 'not_asked', 'asked', 'confirmed', 'denied'],
      data_request_state: ['open', 'closed'],
      data_request_type: ['copy', 'move', 'correct', 'delete', 'other'],
      email_delivery: ['instant', 'daily', 'off'],
      embed_service: ['youtube', 'vimeo', 'loom', 'spotify', 'apple_music'],
      export_kind: ['all_my_data', 'my_stories', 'data_request'],
      export_state: ['building', 'ready'],
      forum_accent: ['plum', 'sky', 'blush', 'sage', 'gold'],
      language_status: ['open', 'ready', 'closed'],
      legal_check_status: ['not_started', 'in_progress', 'done'],
      library_audience: ['only_me', 'people_i_follow', 'everyone'],
      library_shelf: ['reading', 'saved', 'finished'],
      market_status: ['open', 'ready', 'closed'],
      message_audience: ['everyone', 'people_i_follow', 'nobody'],
      moderated_state: ['hidden', 'removed'],
      moderation_action: [
        'no_action',
        'hide',
        'remove',
        'restrict',
        'warn',
        'suspend',
        'ban',
        'public_note',
      ],
      notification_kind: [
        'new_chapter',
        'comment_on_chapter',
        'comment_reply',
        'comment_reactions',
        'new_follower',
        'moderation_decision',
        'report_outcome',
        'appeal_decided',
        'moderator_mail_reply',
        'tag_rejected',
        'age_check_decided',
        'age_check_18_invite',
        'parental_consent_agreed',
        'parental_consent_withdrawn',
        'login_method_added',
        'login_method_removed',
        'teacher_check_decided',
        'teacher_badge_removed',
        'data_export_ready',
        'stories_export_ready',
        'reading_reminder',
        'story_finished',
        'space_join_request',
        'space_join_approved',
        'customisation_change_requested',
        'certificate_issued',
        'class_archived',
        'story_changed_by_staff',
        'data_request_confirm',
        'data_request_extended',
        'data_request_copy_ready',
        'picture_opened_by_staff',
        'landing_entries_open',
        'rank_reached',
        'space_handover_offered',
        'story_featured',
        'spotlight_consent_agreed',
        'spotlight_consent_withdrawn',
        'waitlist_admitted',
        'live_session_soon',
        'home_comment_invited',
        'forum_reply',
        'assignment_due',
        'account_unused_month',
        'account_unused_week',
        'account_unused_nudge',
        'account_unused_closed',
        'class_competition_won',
        'class_competition_results',
        'class_readers_choice',
        'comments_resumed',
        'story_completed',
        'space_moderator_invited',
        'profile_changed_by_staff',
        'series_new_book',
        'first_reader_invited',
        'first_reader_answered',
        'team_message',
      ],
      picture_kind: [
        'cover',
        'avatar',
        'chapter_picture',
        'drawing',
        'quote_card',
        'space_banner',
        'atlas_image',
        'signature_picture',
        'landing_picture',
        'sponsor_creative',
        'brand_asset',
        'space_logo',
        'certificate_crest',
      ],
      picture_status: ['pending', 'passed', 'held', 'approved', 'removed'],
      profile_audience: ['everyone', 'members', 'people_i_follow'],
      reaction_kind: ['heart', 'fire', 'laugh', 'wow', 'sad', 'star'],
      reader_level: ['new_reader', 'reader', 'bookworm', 'story_devourer'],
      reading_font: ['sans', 'serif', 'dyslexia_friendly', 'atkinson_hyperlegible'],
      reading_line_spacing: ['compact', 'normal', 'wide'],
      reading_line_width: ['narrow', 'medium', 'wide'],
      reading_paper: ['white', 'sepia', 'grey', 'black'],
      remembered_place_kind: ['story_edition', 'atlas_section', 'write_caret', 'atlas_hint'],
      report_reason: [
        'illegal_content',
        'harassment',
        'insults',
        'self_harm',
        'child_sexual_content',
        'threat_to_minor',
        'terrorism',
        'hate',
        'spam',
        'copyright',
        'copied_published_work',
        'undisclosed_ai',
        'other',
      ],
      reportable_type: [
        'profile',
        'story',
        'chapter',
        'comment',
        'picture',
        'embed',
        'atlas_item',
        'message',
        'forum_thread',
        'forum_post',
        'space',
        'space_join_note',
        'reading_list',
        'class_point_note',
        'class_teacher_note',
        'class_competition',
        'story_series',
        'shared_draft',
        'first_reader_answer',
      ],
      revision_reason: ['published', 'edited', 'restored', 'autosave'],
      safety_contact_kind: [
        'emergency',
        'child_helpline',
        'csam_hotline',
        'crisis_youth',
        'police_online_child',
        'regulator',
      ],
      sanction_kind: ['warning', 'suspension', 'ban', 'reporting_pause'],
      space_age_group: ['under_16', '16_plus'],
      space_banner: [
        'plum',
        'night',
        'forest',
        'gold',
        'cobalt',
        'ember',
        'rose',
        'teal',
        'berry',
        'ink',
        'lilac',
        'sky_mist',
        'peach',
        'mint',
        'butter',
        'blush',
      ],
      space_joining: ['approve', 'open'],
      space_kind: ['open', 'class'],
      space_member_role: ['owner', 'member', 'moderator'],
      space_member_status: ['pending', 'active'],
      space_posting: ['anyone', 'members'],
      space_power: ['posts', 'members', 'settings', 'mail'],
      space_readers: ['members', 'everybody'],
      sponsor_campaign_state: ['draft', 'in_review', 'approved', 'sent_back', 'ended'],
      sponsor_placement: [
        'chapter_banner',
        'list_banner',
        'discover_banner',
        'category',
        'contest',
        'featured_slot',
      ],
      staff_permission: ['safeguarding', 'teacher_checks', 'on_call', 'picture_review'],
      staff_role: ['owner', 'admin', 'moderator', 'support', 'content_editor'],
      statement_action: [
        'hide',
        'remove',
        'restrict',
        'warn',
        'suspend',
        'ban',
        'public_note',
        'reporting_pause',
        'rating_raised',
        'ai_label_added',
        'title_hidden',
        'cover_hidden',
        'contest_disqualified',
      ],
      statement_ground: ['terms', 'law'],
      story_rating: ['all_ages', '13_plus', '16_plus', '18_plus'],
      story_rating_reason: [
        'sexual_content',
        'nudity',
        'graphic_violence',
        'strong_language',
        'drugs',
        'self_harm',
        'dark_themes',
      ],
      story_visibility: ['public', 'unlisted', 'private'],
      support_message_kind: ['from_requester', 'staff_reply', 'internal_note'],
      support_ticket_category: [
        'account',
        'writing',
        'reading',
        'safety_question',
        'school_or_university',
        'bug',
        'other',
      ],
      support_ticket_channel: ['email', 'contact_form', 'in_app'],
      support_ticket_close_reason: ['solved', 'no_answer', 'duplicate', 'cannot_help'],
      support_ticket_priority: ['low', 'normal', 'high', 'urgent'],
      support_ticket_status: ['new', 'open', 'pending_on_user', 'on_hold', 'solved', 'closed'],
      tag_status: ['waiting', 'approved', 'rejected'],
      waitlist_interest: ['write', 'read', 'both'],
      writer_rank: ['new_writer', 'writer', 'storyteller', 'novelist'],
    },
  },
} as const;
