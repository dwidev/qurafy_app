// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:dio/dio.dart' as _i361;
import 'package:firebase_auth/firebase_auth.dart' as _i59;
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:google_sign_in/google_sign_in.dart' as _i116;
import 'package:injectable/injectable.dart' as _i526;
import 'package:shared_preferences/shared_preferences.dart' as _i460;

import '../../features/analytics/data/datasources/analytics_remote_data_source.dart'
    as _i965;
import '../../features/analytics/data/repositories/analytics_repository_impl.dart'
    as _i425;
import '../../features/analytics/domain/repositories/analytics_repository.dart'
    as _i1044;
import '../../features/analytics/domain/usecases/get_analytics_use_case.dart'
    as _i237;
import '../../features/analytics/domain/usecases/refresh_analytics_use_case.dart'
    as _i379;
import '../../features/analytics/presentation/bloc/analytics_bloc.dart' as _i70;
import '../../features/auth/data/datasources/auth_local_data_source.dart'
    as _i852;
import '../../features/auth/data/datasources/auth_remote_data_source.dart'
    as _i107;
import '../../features/auth/data/datasources/firebase_auth_remote_data_source.dart'
    as _i692;
import '../../features/auth/data/repositories/auth_repository_impl.dart'
    as _i153;
import '../../features/auth/domain/repositories/auth_repository.dart' as _i787;
import '../../features/auth/domain/usecases/check_auth_status_use_case.dart'
    as _i489;
import '../../features/auth/domain/usecases/get_current_user_use_case.dart'
    as _i75;
import '../../features/auth/domain/usecases/logout_use_case.dart' as _i711;
import '../../features/auth/domain/usecases/sign_in_with_google_use_case.dart'
    as _i1014;
import '../../features/auth/presentation/bloc/auth_bloc.dart' as _i797;
import '../../features/focus_lock/data/datasources/focus_lock_local_data_source.dart'
    as _i695;
import '../../features/focus_lock/data/repositories/focus_lock_repository_impl.dart'
    as _i62;
import '../../features/focus_lock/domain/repositories/focus_lock_repository.dart'
    as _i732;
import '../../features/focus_lock/domain/usecases/apply_focus_lock_use_case.dart'
    as _i303;
import '../../features/focus_lock/domain/usecases/get_focus_lock_config_use_case.dart'
    as _i1034;
import '../../features/focus_lock/domain/usecases/get_focus_lock_status_use_case.dart'
    as _i42;
import '../../features/focus_lock/domain/usecases/open_focus_lock_permission_settings_use_case.dart'
    as _i261;
import '../../features/focus_lock/domain/usecases/pick_focus_lock_apps_use_case.dart'
    as _i363;
import '../../features/focus_lock/domain/usecases/reconcile_focus_lock_use_case.dart'
    as _i360;
import '../../features/focus_lock/domain/usecases/release_focus_lock_use_case.dart'
    as _i701;
import '../../features/focus_lock/domain/usecases/request_focus_lock_auth_use_case.dart'
    as _i84;
import '../../features/focus_lock/presentation/bloc/focus_lock_bloc.dart'
    as _i839;
import '../../features/habit_tracker/data/datasources/habit_reminder_scheduler_local_data_source.dart'
    as _i537;
import '../../features/habit_tracker/data/datasources/habit_remote_data_source.dart'
    as _i115;
import '../../features/habit_tracker/data/repositories/habit_repository_impl.dart'
    as _i951;
import '../../features/habit_tracker/domain/repositories/habit_reminder_scheduler.dart'
    as _i427;
import '../../features/habit_tracker/domain/repositories/habit_repository.dart'
    as _i579;
import '../../features/habit_tracker/domain/usecases/create_habit_use_case.dart'
    as _i34;
import '../../features/habit_tracker/domain/usecases/delete_habit_use_case.dart'
    as _i123;
import '../../features/habit_tracker/domain/usecases/get_habits_use_case.dart'
    as _i215;
import '../../features/habit_tracker/domain/usecases/set_habit_entry_use_case.dart'
    as _i513;
import '../../features/habit_tracker/domain/usecases/set_habit_pinned_use_case.dart'
    as _i226;
import '../../features/habit_tracker/domain/usecases/set_prayer_done_use_case.dart'
    as _i703;
import '../../features/habit_tracker/domain/usecases/sync_habit_reminders_use_case.dart'
    as _i363;
import '../../features/habit_tracker/domain/usecases/update_habit_use_case.dart'
    as _i937;
import '../../features/habit_tracker/domain/usecases/watch_habit_created_use_case.dart'
    as _i112;
import '../../features/habit_tracker/domain/usecases/watch_habit_deleted_use_case.dart'
    as _i121;
import '../../features/habit_tracker/domain/usecases/watch_habit_entry_changed_use_case.dart'
    as _i856;
import '../../features/habit_tracker/domain/usecases/watch_habit_updated_use_case.dart'
    as _i969;
import '../../features/habit_tracker/domain/usecases/watch_prayer_done_changed_use_case.dart'
    as _i481;
import '../../features/habit_tracker/presentation/bloc/habit_tracker_bloc.dart'
    as _i122;
import '../../features/haid/data/datasources/haid_remote_data_source.dart'
    as _i801;
import '../../features/haid/data/repositories/haid_repository_impl.dart'
    as _i391;
import '../../features/haid/domain/repositories/haid_repository.dart' as _i622;
import '../../features/haid/domain/repositories/haid_status_reader.dart'
    as _i752;
import '../../features/haid/domain/usecases/activate_haid_tracker_use_case.dart'
    as _i492;
import '../../features/haid/domain/usecases/create_haid_period_use_case.dart'
    as _i206;
import '../../features/haid/domain/usecases/delete_haid_period_use_case.dart'
    as _i316;
import '../../features/haid/domain/usecases/end_haid_period_use_case.dart'
    as _i396;
import '../../features/haid/domain/usecases/get_haid_periods_use_case.dart'
    as _i899;
import '../../features/haid/domain/usecases/get_haid_summary_use_case.dart'
    as _i389;
import '../../features/haid/domain/usecases/update_haid_period_use_case.dart'
    as _i726;
import '../../features/haid/haid_module.dart' as _i725;
import '../../features/haid/presentation/bloc/haid_cubit.dart' as _i606;
import '../../features/haid/presentation/services/haid_notification_center.dart'
    as _i419;
import '../../features/home/presentation/bloc/home_bloc.dart' as _i202;
import '../../features/inspiration/data/datasources/inspiration_remote_data_source.dart'
    as _i21;
import '../../features/inspiration/data/repositories/inspiration_repository_impl.dart'
    as _i547;
import '../../features/inspiration/domain/repositories/inspiration_repository.dart'
    as _i931;
import '../../features/inspiration/domain/usecases/get_inspiration_categories_use_case.dart'
    as _i1003;
import '../../features/inspiration/domain/usecases/get_inspiration_category_use_case.dart'
    as _i253;
import '../../features/inspiration/presentation/cubit/inspiration_categories_cubit.dart'
    as _i727;
import '../../features/inspiration/presentation/cubit/inspiration_detail_cubit.dart'
    as _i628;
import '../../features/journey/data/datasources/calendar_remote_data_source.dart'
    as _i259;
import '../../features/journey/data/repositories/calendar_repository_impl.dart'
    as _i965;
import '../../features/journey/domain/repositories/calendar_repository.dart'
    as _i740;
import '../../features/journey/domain/usecases/get_calendar_use_cases.dart'
    as _i74;
import '../../features/journey/presentation/bloc/calendar_bloc.dart' as _i11;
import '../../features/khatam/data/datasources/khatam_remote_data_source.dart'
    as _i208;
import '../../features/khatam/data/repositories/khatam_repository_impl.dart'
    as _i361;
import '../../features/khatam/domain/repositories/khatam_repository.dart'
    as _i652;
import '../../features/khatam/domain/services/khatam_notification_center.dart'
    as _i637;
import '../../features/khatam/domain/services/khatam_widget_data_service.dart'
    as _i787;
import '../../features/khatam/domain/usecases/cancel_plan_use_case.dart'
    as _i89;
import '../../features/khatam/domain/usecases/complete_schedule_use_case.dart'
    as _i476;
import '../../features/khatam/domain/usecases/create_khatam_plan_use_case.dart'
    as _i396;
import '../../features/khatam/domain/usecases/create_reading_session_use_case.dart'
    as _i448;
import '../../features/khatam/domain/usecases/decrypt_reflection_use_case.dart'
    as _i998;
import '../../features/khatam/domain/usecases/export_khatam_archives_use_case.dart'
    as _i523;
import '../../features/khatam/domain/usecases/get_active_khatam_plan_use_case.dart'
    as _i142;
import '../../features/khatam/domain/usecases/get_khatam_archive_share_summary_use_case.dart'
    as _i795;
import '../../features/khatam/domain/usecases/get_khatam_archive_use_case.dart'
    as _i1032;
import '../../features/khatam/domain/usecases/get_khatam_archives_use_case.dart'
    as _i95;
import '../../features/khatam/domain/usecases/get_plan_overview_use_case.dart'
    as _i519;
import '../../features/khatam/domain/usecases/get_plan_schedules_use_case.dart'
    as _i162;
import '../../features/khatam/domain/usecases/get_reading_sessions_use_case.dart'
    as _i1004;
import '../../features/khatam/domain/usecases/get_schedule_share_summary_use_case.dart'
    as _i206;
import '../../features/khatam/domain/usecases/get_today_schedule_use_case.dart'
    as _i927;
import '../../features/khatam/domain/usecases/pause_plan_use_case.dart'
    as _i850;
import '../../features/khatam/domain/usecases/regenerate_plan_use_case.dart'
    as _i214;
import '../../features/khatam/domain/usecases/resume_plan_use_case.dart'
    as _i373;
import '../../features/khatam/domain/usecases/watch_plan_cancelled_use_case.dart'
    as _i329;
import '../../features/khatam/domain/usecases/watch_plan_updated_use_case.dart'
    as _i644;
import '../../features/khatam/domain/usecases/watch_schedule_completed_use_case.dart'
    as _i969;
import '../../features/khatam/domain/usecases/watch_session_created_use_case.dart'
    as _i550;
import '../../features/khatam/presentation/bloc/khatam_archive/khatam_archive_bloc.dart'
    as _i850;
import '../../features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart'
    as _i828;
import '../../features/khatam/presentation/bloc/reading_sessions/reading_sessions_cubit.dart'
    as _i1067;
import '../../features/khatam/presentation/bloc/today_schedule/today_schedule_bloc.dart'
    as _i78;
import '../../features/khatam/presentation/services/khatam_archive_file_service.dart'
    as _i353;
import '../../features/khatam_group/data/datasources/khatam_group_remote_data_source.dart'
    as _i402;
import '../../features/khatam_group/data/repositories/khatam_group_repository_impl.dart'
    as _i57;
import '../../features/khatam_group/domain/repositories/khatam_group_repository.dart'
    as _i989;
import '../../features/khatam_group/domain/services/khatam_group_widget_data_service.dart'
    as _i189;
import '../../features/khatam_group/domain/services/relay_slot_take_notifier.dart'
    as _i273;
import '../../features/khatam_group/domain/usecases/create_group_reading_session_use_case.dart'
    as _i300;
import '../../features/khatam_group/domain/usecases/create_group_use_case.dart'
    as _i292;
import '../../features/khatam_group/domain/usecases/delete_group_use_case.dart'
    as _i246;
import '../../features/khatam_group/domain/usecases/get_group_analytics_use_case.dart'
    as _i678;
import '../../features/khatam_group/domain/usecases/get_group_detail_use_case.dart'
    as _i310;
import '../../features/khatam_group/domain/usecases/get_group_relay_slot_verses_use_case.dart'
    as _i782;
import '../../features/khatam_group/domain/usecases/get_group_relay_slots_use_case.dart'
    as _i561;
import '../../features/khatam_group/domain/usecases/get_member_relay_analytics_use_case.dart'
    as _i789;
import '../../features/khatam_group/domain/usecases/get_my_group_use_case.dart'
    as _i315;
import '../../features/khatam_group/domain/usecases/group_history_use_cases.dart'
    as _i637;
import '../../features/khatam_group/domain/usecases/group_invitation_use_cases.dart'
    as _i796;
import '../../features/khatam_group/domain/usecases/group_invite_use_cases.dart'
    as _i182;
import '../../features/khatam_group/domain/usecases/join_group_use_case.dart'
    as _i1040;
import '../../features/khatam_group/domain/usecases/leave_group_use_case.dart'
    as _i965;
import '../../features/khatam_group/domain/usecases/regenerate_group_relay_slots_use_case.dart'
    as _i840;
import '../../features/khatam_group/domain/usecases/restore_group_use_case.dart'
    as _i501;
import '../../features/khatam_group/domain/usecases/search_group_users_use_case.dart'
    as _i605;
import '../../features/khatam_group/domain/usecases/set_group_consent_use_case.dart'
    as _i873;
import '../../features/khatam_group/domain/usecases/start_group_use_case.dart'
    as _i538;
import '../../features/khatam_group/domain/usecases/take_relay_slot_use_case.dart'
    as _i936;
import '../../features/khatam_group/domain/usecases/update_group_use_case.dart'
    as _i860;
import '../../features/khatam_group/domain/usecases/watch_group_changed_use_case.dart'
    as _i1003;
import '../../features/khatam_group/domain/usecases/watch_group_session_created_use_case.dart'
    as _i33;
import '../../features/khatam_group/presentation/bloc/analytics/group_analytics_bloc.dart'
    as _i245;
import '../../features/khatam_group/presentation/bloc/group_detail/group_detail_bloc.dart'
    as _i221;
import '../../features/khatam_group/presentation/bloc/group_privacy/group_privacy_bloc.dart'
    as _i632;
import '../../features/khatam_group/presentation/bloc/group_reading_session/group_reading_session_bloc.dart'
    as _i216;
import '../../features/khatam_group/presentation/bloc/group_settings/group_settings_bloc.dart'
    as _i415;
import '../../features/khatam_group/presentation/bloc/history/group_history_bloc.dart'
    as _i708;
import '../../features/khatam_group/presentation/bloc/invitations/group_invitations_bloc.dart'
    as _i419;
import '../../features/khatam_group/presentation/bloc/manage_invite/manage_invite_bloc.dart'
    as _i800;
import '../../features/khatam_group/presentation/bloc/member_analytics/group_member_analytics_bloc.dart'
    as _i70;
import '../../features/khatam_group/presentation/bloc/my_group/my_group_bloc.dart'
    as _i588;
import '../../features/khatam_group/presentation/bloc/rotation_board/group_rotation_board_bloc.dart'
    as _i695;
import '../../features/khatam_group/presentation/bloc/user_search/user_search_bloc.dart'
    as _i120;
import '../../features/media_player/data/repositories/media_settings_repository_impl.dart'
    as _i48;
import '../../features/media_player/data/repositories/playback_history_repository_impl.dart'
    as _i86;
import '../../features/media_player/domain/repositories/media_settings_repository.dart'
    as _i910;
import '../../features/media_player/domain/repositories/playback_history_repository.dart'
    as _i902;
import '../../features/media_player/presentation/bloc/catalog/media_catalog_cubit.dart'
    as _i406;
import '../../features/media_player/presentation/bloc/history/playback_history_cubit.dart'
    as _i972;
import '../../features/media_player/presentation/bloc/playback/media_playback_cubit.dart'
    as _i268;
import '../../features/media_player/presentation/bloc/settings/media_settings_cubit.dart'
    as _i74;
import '../../features/milestone/data/datasources/milestone_remote_data_source.dart'
    as _i247;
import '../../features/milestone/data/repositories/milestone_repository_impl.dart'
    as _i131;
import '../../features/milestone/domain/repositories/milestone_repository.dart'
    as _i504;
import '../../features/milestone/domain/usecases/get_milestones_use_case.dart'
    as _i754;
import '../../features/milestone/presentation/cubit/milestone_cubit.dart'
    as _i77;
import '../../features/notification/data/datasources/notification_remote_data_source.dart'
    as _i906;
import '../../features/notification/data/repositories/notification_repository_impl.dart'
    as _i407;
import '../../features/notification/domain/repositories/notification_repository.dart'
    as _i630;
import '../../features/notification/domain/usecases/get_notification_preferences_use_case.dart'
    as _i913;
import '../../features/notification/domain/usecases/get_notifications_use_case.dart'
    as _i483;
import '../../features/notification/domain/usecases/get_unread_count_use_case.dart'
    as _i646;
import '../../features/notification/domain/usecases/mark_all_read_use_case.dart'
    as _i973;
import '../../features/notification/domain/usecases/mark_notification_read_use_case.dart'
    as _i739;
import '../../features/notification/domain/usecases/update_notification_preferences_use_case.dart'
    as _i187;
import '../../features/notification/presentation/bloc/notification_badge_bloc.dart'
    as _i82;
import '../../features/notification/presentation/bloc/notification_list_bloc.dart'
    as _i856;
import '../../features/notification/presentation/bloc/notification_preferences_bloc.dart'
    as _i1050;
import '../../features/notification/presentation/bloc/notification_push_bloc.dart'
    as _i414;
import '../../features/onboarding/data/datasources/onboarding_profile_local_data_source.dart'
    as _i67;
import '../../features/onboarding/data/datasources/user_timezone_remote_data_source.dart'
    as _i689;
import '../../features/onboarding/data/repositories/onboarding_permission_repository_impl.dart'
    as _i1064;
import '../../features/onboarding/data/repositories/onboarding_profile_repository_impl.dart'
    as _i232;
import '../../features/onboarding/data/repositories/user_timezone_repository_impl.dart'
    as _i1046;
import '../../features/onboarding/domain/repositories/onboarding_permission_repository.dart'
    as _i665;
import '../../features/onboarding/domain/repositories/onboarding_profile_repository.dart'
    as _i828;
import '../../features/onboarding/domain/repositories/user_timezone_repository.dart'
    as _i377;
import '../../features/onboarding/domain/usecases/is_onboarding_profile_done_use_case.dart'
    as _i545;
import '../../features/onboarding/domain/usecases/mark_onboarding_profile_done_use_case.dart'
    as _i754;
import '../../features/onboarding/domain/usecases/resolve_device_timezone_use_case.dart'
    as _i791;
import '../../features/onboarding/domain/usecases/sync_device_timezone_use_case.dart'
    as _i245;
import '../../features/onboarding/domain/usecases/update_user_timezone_use_case.dart'
    as _i556;
import '../../features/onboarding/presentation/cubit/onboarding_intro_cubit.dart'
    as _i979;
import '../../features/onboarding/presentation/cubit/onboarding_permission_cubit.dart'
    as _i563;
import '../../features/onboarding/presentation/cubit/onboarding_profile_cubit.dart'
    as _i320;
import '../../features/prayer_time/data/datasources/adhan_settings_local_data_source.dart'
    as _i969;
import '../../features/prayer_time/data/datasources/prayer_alarm_local_data_source.dart'
    as _i92;
import '../../features/prayer_time/data/datasources/prayer_time_local_data_source.dart'
    as _i912;
import '../../features/prayer_time/data/repositories/adhan_settings_repository_impl.dart'
    as _i16;
import '../../features/prayer_time/data/repositories/prayer_time_repository_impl.dart'
    as _i414;
import '../../features/prayer_time/domain/repositories/adhan_settings_repository.dart'
    as _i139;
import '../../features/prayer_time/domain/repositories/prayer_alarm_scheduler.dart'
    as _i765;
import '../../features/prayer_time/domain/repositories/prayer_time_repository.dart'
    as _i568;
import '../../features/prayer_time/domain/services/prayer_widget_data_service.dart'
    as _i234;
import '../../features/prayer_time/domain/usecases/get_adhan_settings_use_case.dart'
    as _i272;
import '../../features/prayer_time/domain/usecases/get_cached_prayer_schedule_use_case.dart'
    as _i981;
import '../../features/prayer_time/domain/usecases/get_prayer_schedule_use_case.dart'
    as _i175;
import '../../features/prayer_time/domain/usecases/get_prayer_week_schedule_use_case.dart'
    as _i943;
import '../../features/prayer_time/domain/usecases/save_adhan_settings_use_case.dart'
    as _i315;
import '../../features/prayer_time/domain/usecases/sync_prayer_alarms_use_case.dart'
    as _i917;
import '../../features/prayer_time/presentation/bloc/adhan_bloc.dart' as _i260;
import '../../features/prayer_time/presentation/bloc/prayer_time_bloc.dart'
    as _i806;
import '../../features/qibla/data/datasources/qibla_compass_data_source.dart'
    as _i491;
import '../../features/qibla/data/datasources/qibla_local_data_source.dart'
    as _i997;
import '../../features/qibla/data/repositories/qibla_repository_impl.dart'
    as _i232;
import '../../features/qibla/domain/repositories/qibla_repository.dart'
    as _i994;
import '../../features/qibla/domain/usecases/get_qibla_direction_use_case.dart'
    as _i1030;
import '../../features/qibla/domain/usecases/watch_compass_heading_use_case.dart'
    as _i19;
import '../../features/qibla/presentation/bloc/qibla_bloc.dart' as _i106;
import '../../features/quran/data/datasources/quran_remote_data_source.dart'
    as _i704;
import '../../features/quran/data/datasources/reciter_chapter_tracks_local_data_source.dart'
    as _i167;
import '../../features/quran/data/repositories/quran_repository_impl.dart'
    as _i82;
import '../../features/quran/domain/repositories/quran_repository.dart'
    as _i498;
import '../../features/quran/domain/services/daily_verse_widget_data_service.dart'
    as _i246;
import '../../features/quran/domain/usecases/get_ayah_audio_url_use_case.dart'
    as _i872;
import '../../features/quran/domain/usecases/get_cached_mushaf_page_use_case.dart'
    as _i875;
import '../../features/quran/domain/usecases/get_chapter_verses_use_case.dart'
    as _i387;
import '../../features/quran/domain/usecases/get_chapters_use_case.dart'
    as _i658;
import '../../features/quran/domain/usecases/get_juz_list_use_case.dart'
    as _i708;
import '../../features/quran/domain/usecases/get_juz_verses_use_case.dart'
    as _i484;
import '../../features/quran/domain/usecases/get_mushaf_page_use_case.dart'
    as _i951;
import '../../features/quran/domain/usecases/get_quran_metadata_use_case.dart'
    as _i126;
import '../../features/quran/domain/usecases/get_recitations_use_case.dart'
    as _i703;
import '../../features/quran/domain/usecases/get_reciter_chapter_tracks_use_case.dart'
    as _i494;
import '../../features/quran/domain/usecases/get_schedule_verses_use_case.dart'
    as _i1018;
import '../../features/quran/domain/usecases/sync_daily_verse_widget_use_case.dart'
    as _i623;
import '../../features/quran/presentation/bloc/audio/quran_audio_cubit.dart'
    as _i860;
import '../../features/quran/presentation/bloc/audio/quran_word_audio_cubit.dart'
    as _i880;
import '../../features/quran/presentation/bloc/mushaf/mushaf_page_cubit.dart'
    as _i17;
import '../../features/quran/presentation/bloc/reader/reader_bloc.dart'
    as _i136;
import '../../features/quran/presentation/bloc/surah_list/surah_list_bloc.dart'
    as _i930;
import '../../features/read/data/datasources/reading_session_draft_local_data_source.dart'
    as _i310;
import '../../features/read/data/repositories/reading_session_draft_repository_impl.dart'
    as _i670;
import '../../features/read/domain/usecases/clear_reading_session_draft_use_case.dart'
    as _i812;
import '../../features/read/domain/usecases/load_reading_session_draft_use_case.dart'
    as _i437;
import '../../features/read/domain/usecases/save_reading_session_draft_use_case.dart'
    as _i827;
import '../../features/read/presentation/bloc/reading_session_draft_bloc.dart'
    as _i905;
import '../../features/reminders/data/datasources/reminder_remote_data_source.dart'
    as _i194;
import '../../features/reminders/data/repositories/reminder_repository_impl.dart'
    as _i946;
import '../../features/reminders/domain/repositories/reminder_repository.dart'
    as _i488;
import '../../features/reminders/domain/usecases/disable_reminders_use_case.dart'
    as _i329;
import '../../features/reminders/domain/usecases/get_reminders_use_case.dart'
    as _i19;
import '../../features/reminders/domain/usecases/read_cached_reminders_use_case.dart'
    as _i403;
import '../../features/reminders/domain/usecases/record_reminder_opened_use_case.dart'
    as _i684;
import '../../features/reminders/domain/usecases/register_device_use_case.dart'
    as _i471;
import '../../features/reminders/domain/usecases/unregister_device_use_case.dart'
    as _i234;
import '../../features/reminders/domain/usecases/update_reminders_use_case.dart'
    as _i688;
import '../../features/reminders/domain/usecases/watch_reminders_use_case.dart'
    as _i728;
import '../../features/reminders/presentation/bloc/reminder_push_bloc.dart'
    as _i140;
import '../../features/reminders/presentation/bloc/reminder_settings_bloc.dart'
    as _i201;
import '../../features/saved_verses/data/datasources/saved_verses_remote_data_source.dart'
    as _i567;
import '../../features/saved_verses/data/repositories/saved_verses_repository_impl.dart'
    as _i311;
import '../../features/saved_verses/domain/repositories/saved_verses_repository.dart'
    as _i542;
import '../../features/saved_verses/domain/usecases/create_bookmark_use_case.dart'
    as _i378;
import '../../features/saved_verses/domain/usecases/delete_saved_verse_by_verse_use_case.dart'
    as _i559;
import '../../features/saved_verses/domain/usecases/delete_saved_verse_use_case.dart'
    as _i975;
import '../../features/saved_verses/domain/usecases/get_saved_verses_use_case.dart'
    as _i918;
import '../../features/saved_verses/domain/usecases/get_surah_saved_status_use_case.dart'
    as _i948;
import '../../features/saved_verses/domain/usecases/toggle_favorite_use_case.dart'
    as _i258;
import '../../features/saved_verses/domain/usecases/update_bookmark_note_use_case.dart'
    as _i903;
import '../../features/saved_verses/presentation/bloc/saved_verses_bloc.dart'
    as _i885;
import '../../features/settings/data/datasources/settings_remote_data_source.dart'
    as _i188;
import '../../features/settings/data/repositories/settings_repository_impl.dart'
    as _i955;
import '../../features/settings/domain/repositories/settings_repository.dart'
    as _i674;
import '../../features/settings/domain/repositories/user_profile_reader.dart'
    as _i855;
import '../../features/settings/domain/usecases/get_settings_use_case.dart'
    as _i1064;
import '../../features/settings/domain/usecases/update_settings_use_case.dart'
    as _i932;
import '../../features/settings/presentation/bloc/reciters/reciters_cubit.dart'
    as _i672;
import '../../features/settings/presentation/bloc/settings_bloc.dart' as _i585;
import '../../features/settings/presentation/cubit/user_profile_cubit.dart'
    as _i588;
import '../../features/settings/settings_module.dart' as _i407;
import '../../features/share_card/presentation/bloc/share_card_session_cubit.dart'
    as _i540;
import '../../features/share_card/presentation/bloc/share_card_tool_settings_cubit.dart'
    as _i680;
import '../../features/share_card/presentation/services/share_card_image_service.dart'
    as _i694;
import '../../features/splash/presentation/bloc/splash_bloc.dart' as _i442;
import '../../features/subscription/data/datasources/billing_service.dart'
    as _i9;
import '../../features/subscription/data/datasources/entitlement_local_data_source.dart'
    as _i289;
import '../../features/subscription/data/datasources/subscription_remote_data_source.dart'
    as _i663;
import '../../features/subscription/data/datasources/verified_purchase_token_store.dart'
    as _i982;
import '../../features/subscription/data/repositories/subscription_repository_impl.dart'
    as _i331;
import '../../features/subscription/domain/repositories/subscription_repository.dart'
    as _i185;
import '../../features/subscription/domain/usecases/acknowledge_entitlement_trophies_use_case.dart'
    as _i649;
import '../../features/subscription/domain/usecases/get_subscription_history_use_case.dart'
    as _i489;
import '../../features/subscription/domain/usecases/get_subscription_plans_use_case.dart'
    as _i623;
import '../../features/subscription/domain/usecases/resolve_entitlement_use_case.dart'
    as _i251;
import '../../features/subscription/domain/usecases/verify_purchase_use_case.dart'
    as _i278;
import '../../features/subscription/presentation/cubit/entitlement_cubit.dart'
    as _i157;
import '../../features/subscription/presentation/cubit/purchase_cubit.dart'
    as _i833;
import '../../features/subscription/presentation/cubit/subscription_plans_cubit.dart'
    as _i809;
import '../../features/subscription/presentation/purchase_reconciler.dart'
    as _i533;
import '../../features/tafsir/data/datasources/tafsir_remote_data_source.dart'
    as _i393;
import '../../features/tafsir/data/repositories/tafsir_repository_impl.dart'
    as _i898;
import '../../features/tafsir/domain/repositories/tafsir_repository.dart'
    as _i403;
import '../../features/tafsir/domain/usecases/get_tafsir_use_case.dart' as _i29;
import '../../features/tafsir/presentation/bloc/tafsir_bloc.dart' as _i357;
import '../../features/weekly_recap/data/datasources/weekly_recap_local_data_source.dart'
    as _i857;
import '../../features/weekly_recap/data/datasources/weekly_recap_remote_data_source.dart'
    as _i896;
import '../../features/weekly_recap/data/repositories/weekly_recap_repository_impl.dart'
    as _i938;
import '../../features/weekly_recap/domain/repositories/weekly_recap_repository.dart'
    as _i96;
import '../../features/weekly_recap/domain/usecases/get_weekly_recap_use_case.dart'
    as _i397;
import '../../features/weekly_recap/presentation/cubit/weekly_recap_cubit.dart'
    as _i639;
import '../../features/zakat/data/datasources/gold_price_local_data_source.dart'
    as _i348;
import '../../features/zakat/data/datasources/gold_price_remote_data_source.dart'
    as _i113;
import '../../features/zakat/data/repositories/gold_price_repository_impl.dart'
    as _i577;
import '../../features/zakat/domain/repositories/gold_price_repository.dart'
    as _i712;
import '../../features/zakat/domain/usecases/calculate_zakat_use_case.dart'
    as _i319;
import '../../features/zakat/domain/usecases/get_gold_price_per_gram_use_case.dart'
    as _i874;
import '../../features/zakat/presentation/bloc/zakat_bloc.dart' as _i167;
import '../../features/zikir/presentation/cubit/zikir_counter_cubit.dart'
    as _i862;
import '../localization/locale_cubit.dart' as _i960;
import '../monitoring/alice_service.dart' as _i630;
import '../network/dio_client.dart' as _i667;
import '../reader/reading_session_draft_repository.dart' as _i103;
import '../security/reflection_cipher_service.dart' as _i590;
import '../services/audio/adhan_audio_service.dart' as _i289;
import '../services/audio/ambient_audio_service.dart' as _i429;
import '../services/audio/chapter_audio_handler.dart' as _i290;
import '../services/audio/chapter_audio_player_service.dart' as _i253;
import '../services/audio/quran_audio_player_service.dart' as _i715;
import '../services/audio/quran_word_audio_player_service.dart' as _i418;
import '../services/base_push_notification_service.dart' as _i845;
import '../services/entitlement_notification_presenter.dart' as _i486;
import '../services/focus_lock_service.dart' as _i900;
import '../services/live_activity_service.dart' as _i1053;
import '../services/location_service.dart' as _i669;
import '../services/media/ambient_media_service.dart' as _i144;
import '../services/media/ambient_video_player_service.dart' as _i61;
import '../services/quran_cache_manager.dart' as _i109;
import '../services/reminder_notification_presenter.dart' as _i829;
import '../services/reminder_push_notification_service.dart' as _i774;
import '../services/system_notification_presenter.dart' as _i569;
import '../services/system_push_notification_service.dart' as _i491;
import '../session/session_expiry_notifier.dart' as _i838;
import '../storage/qurafy_in_memory_cache_manager.dart' as _i427;
import '../storage/qurafy_preference_store.dart' as _i670;
import '../storage/secure_storage_service.dart' as _i666;
import 'register_module.dart' as _i291;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    final haidModule = _$HaidModule();
    final settingsModule = _$SettingsModule();
    await gh.factoryAsync<_i460.SharedPreferences>(
      () => registerModule.sharedPreferences,
      preResolve: true,
    );
    gh.factory<_i791.ResolveDeviceTimezoneUseCase>(
      () => const _i791.ResolveDeviceTimezoneUseCase(),
    );
    gh.factory<_i680.ShareCardToolSettingsCubit>(
      () => _i680.ShareCardToolSettingsCubit(),
    );
    gh.factory<_i319.CalculateZakatUseCase>(
      () => const _i319.CalculateZakatUseCase(),
    );
    gh.lazySingleton<_i361.Dio>(() => registerModule.dio);
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => registerModule.secureStorage,
    );
    gh.lazySingleton<_i59.FirebaseAuth>(() => registerModule.firebaseAuth);
    gh.lazySingleton<_i116.GoogleSignIn>(() => registerModule.googleSignIn);
    gh.lazySingleton<_i630.AliceService>(() => _i630.AliceService());
    gh.lazySingleton<_i289.AdhanAudioService>(
      () => _i289.AdhanAudioService(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i429.AmbientAudioService>(
      () => _i429.AmbientAudioService(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i253.ChapterAudioPlayerService>(
      () => _i253.ChapterAudioPlayerService(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i715.QuranAudioPlayerService>(
      () => _i715.QuranAudioPlayerService(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i418.QuranWordAudioPlayerService>(
      () => _i418.QuranWordAudioPlayerService(),
    );
    gh.lazySingleton<_i845.BasePushNotificationService>(
      () => _i845.BasePushNotificationService(),
    );
    gh.lazySingleton<_i486.EntitlementNotificationPresenter>(
      () => _i486.EntitlementNotificationPresenter(),
    );
    gh.lazySingleton<_i900.FocusLockService>(() => _i900.FocusLockService());
    gh.lazySingleton<_i1053.LiveActivityService>(
      () => _i1053.LiveActivityService(),
    );
    gh.lazySingleton<_i669.LocationService>(() => _i669.LocationService());
    gh.lazySingleton<_i61.AmbientVideoPlayerService>(
      () => _i61.AmbientVideoPlayerService(),
    );
    gh.lazySingleton<_i109.QuranCacheManager>(() => _i109.QuranCacheManager());
    gh.lazySingleton<_i829.ReminderNotificationPresenter>(
      () => _i829.ReminderNotificationPresenter(),
    );
    gh.lazySingleton<_i774.ReminderPushNotificationService>(
      () => _i774.ReminderPushNotificationService(),
    );
    gh.lazySingleton<_i569.SystemNotificationPresenter>(
      () => _i569.SystemNotificationPresenter(),
    );
    gh.lazySingleton<_i491.SystemPushNotificationService>(
      () => _i491.SystemPushNotificationService(),
    );
    gh.lazySingleton<_i838.SessionExpiryNotifier>(
      () => _i838.SessionExpiryNotifier(),
    );
    gh.lazySingleton<_i427.QurafyInMemoryCacheManager>(
      () => _i427.QurafyInMemoryCacheManager(),
    );
    gh.lazySingleton<_i787.KhatamWidgetDataService>(
      () => _i787.KhatamWidgetDataService(),
    );
    gh.lazySingleton<_i353.KhatamArchiveFileService>(
      () => _i353.KhatamArchiveFileService(),
    );
    gh.lazySingleton<_i189.KhatamGroupWidgetDataService>(
      () => _i189.KhatamGroupWidgetDataService(),
    );
    gh.lazySingleton<_i273.RelaySlotTakeNotifier>(
      () => _i273.RelaySlotTakeNotifier(),
    );
    gh.lazySingleton<_i234.PrayerWidgetDataService>(
      () => _i234.PrayerWidgetDataService(),
    );
    gh.lazySingleton<_i246.DailyVerseWidgetDataService>(
      () => _i246.DailyVerseWidgetDataService(),
    );
    gh.lazySingleton<_i694.ShareCardImageService>(
      () => _i694.ShareCardImageService(),
    );
    gh.lazySingleton<_i419.HaidNotificationCenter>(
      () =>
          _i419.HaidNotificationCenter(gh<_i569.SystemNotificationPresenter>()),
    );
    gh.lazySingleton<_i637.KhatamNotificationCenter>(
      () => _i637.KhatamNotificationCenter(
        gh<_i569.SystemNotificationPresenter>(),
      ),
    );
    gh.lazySingleton<_i670.QurafyPreferenceStore>(
      () => _i670.QurafyPreferenceStore(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i695.FocusLockLocalDataSource>(
      () => _i695.FocusLockLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i969.AdhanSettingsLocalDataSource>(
      () => _i969.AdhanSettingsLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i310.ReadingSessionDraftLocalDataSource>(
      () => _i310.ReadingSessionDraftLocalDataSource(
        gh<_i460.SharedPreferences>(),
      ),
    );
    gh.lazySingleton<_i857.WeeklyRecapLocalDataSource>(
      () => _i857.WeeklyRecapLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i348.GoldPriceLocalDataSource>(
      () => _i348.GoldPriceLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i997.QiblaLocalDataSource>(
      () => _i997.QiblaLocalDataSourceImpl(gh<_i669.LocationService>()),
    );
    gh.lazySingleton<_i491.QiblaCompassDataSource>(
      () => const _i491.QiblaCompassDataSourceImpl(),
    );
    gh.lazySingleton<_i9.BillingService>(() => _i9.PlayBillingService());
    gh.lazySingleton<_i289.EntitlementLocalDataSource>(
      () => _i289.EntitlementLocalDataSourceImpl(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i144.AmbientMediaService>(
      () => _i144.AmbientMediaService(
        gh<_i429.AmbientAudioService>(),
        gh<_i61.AmbientVideoPlayerService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i427.HabitReminderScheduler>(
      () => _i537.HabitReminderSchedulerLocalDataSource(
        gh<_i460.SharedPreferences>(),
      ),
    );
    gh.lazySingleton<_i912.PrayerTimeLocalDataSource>(
      () => _i912.PrayerTimeLocalDataSourceImpl(gh<_i669.LocationService>()),
    );
    gh.lazySingleton<_i113.GoldPriceRemoteDataSource>(
      () => _i113.GoldPriceRemoteDataSourceImpl(),
    );
    gh.lazySingleton<_i290.ChapterAudioHandler>(
      () => _i290.ChapterAudioHandler(gh<_i253.ChapterAudioPlayerService>()),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i732.FocusLockRepository>(
      () => _i62.FocusLockRepositoryImpl(
        gh<_i695.FocusLockLocalDataSource>(),
        gh<_i900.FocusLockService>(),
      ),
    );
    gh.lazySingleton<_i665.OnboardingPermissionRepository>(
      () => _i1064.OnboardingPermissionRepositoryImpl(
        gh<_i670.QurafyPreferenceStore>(),
      ),
    );
    gh.factory<_i363.SyncHabitRemindersUseCase>(
      () => _i363.SyncHabitRemindersUseCase(gh<_i427.HabitReminderScheduler>()),
    );
    gh.lazySingleton<_i982.VerifiedPurchaseTokenStore>(
      () => _i982.VerifiedPurchaseTokenStore(gh<_i670.QurafyPreferenceStore>()),
    );
    gh.lazySingleton<_i103.ReadingSessionDraftRepository>(
      () => _i670.ReadingSessionDraftRepositoryImpl(
        gh<_i310.ReadingSessionDraftLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i910.MediaSettingsRepository>(
      () => _i48.MediaSettingsRepositoryImpl(gh<_i670.QurafyPreferenceStore>()),
    );
    gh.lazySingleton<_i67.OnboardingProfileLocalDataSource>(
      () => _i67.OnboardingProfileLocalDataSourceImpl(
        gh<_i670.QurafyPreferenceStore>(),
      ),
    );
    gh.lazySingleton<_i692.FirebaseAuthRemoteDataSource>(
      () => _i692.FirebaseAuthRemoteDataSourceImpl(
        gh<_i59.FirebaseAuth>(),
        gh<_i116.GoogleSignIn>(),
      ),
    );
    gh.lazySingleton<_i666.SecureStorageService>(
      () => _i666.SecureStorageService(gh<_i558.FlutterSecureStorage>()),
    );
    gh.factory<_i623.SyncDailyVerseWidgetUseCase>(
      () => _i623.SyncDailyVerseWidgetUseCase(
        gh<_i246.DailyVerseWidgetDataService>(),
      ),
    );
    gh.factory<_i812.ClearReadingSessionDraftUseCase>(
      () => _i812.ClearReadingSessionDraftUseCase(
        gh<_i103.ReadingSessionDraftRepository>(),
      ),
    );
    gh.factory<_i437.LoadReadingSessionDraftUseCase>(
      () => _i437.LoadReadingSessionDraftUseCase(
        gh<_i103.ReadingSessionDraftRepository>(),
      ),
    );
    gh.factory<_i827.SaveReadingSessionDraftUseCase>(
      () => _i827.SaveReadingSessionDraftUseCase(
        gh<_i103.ReadingSessionDraftRepository>(),
      ),
    );
    gh.lazySingleton<_i667.DioClient>(
      () => _i667.DioClient(
        gh<_i361.Dio>(),
        gh<_i666.SecureStorageService>(),
        gh<_i630.AliceService>(),
        gh<_i838.SessionExpiryNotifier>(),
      ),
    );
    gh.lazySingleton<_i259.CalendarRemoteDataSource>(
      () => _i259.CalendarRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i712.GoldPriceRepository>(
      () => _i577.GoldPriceRepositoryImpl(
        gh<_i113.GoldPriceRemoteDataSource>(),
        gh<_i348.GoldPriceLocalDataSource>(),
      ),
    );
    gh.factory<_i880.QuranWordAudioCubit>(
      () => _i880.QuranWordAudioCubit(gh<_i418.QuranWordAudioPlayerService>()),
    );
    gh.lazySingleton<_i965.AnalyticsRemoteDataSource>(
      () => _i965.AnalyticsRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i167.ReciterChapterTracksLocalDataSource>(
      () => _i167.ReciterChapterTracksLocalDataSource(
        gh<_i460.SharedPreferences>(),
      ),
    );
    gh.lazySingleton<_i567.SavedVersesRemoteDataSource>(
      () => _i567.SavedVersesRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i902.PlaybackHistoryRepository>(
      () =>
          _i86.PlaybackHistoryRepositoryImpl(gh<_i670.QurafyPreferenceStore>()),
    );
    gh.lazySingleton<_i568.PrayerTimeRepository>(
      () => _i414.PrayerTimeRepositoryImpl(
        gh<_i912.PrayerTimeLocalDataSource>(),
        gh<_i234.PrayerWidgetDataService>(),
        gh<_i427.QurafyInMemoryCacheManager>(),
      ),
    );
    gh.lazySingleton<_i139.AdhanSettingsRepository>(
      () => _i16.AdhanSettingsRepositoryImpl(
        gh<_i969.AdhanSettingsLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i960.LocaleCubit>(
      () => _i960.LocaleCubit(gh<_i670.QurafyPreferenceStore>()),
    );
    gh.lazySingleton<_i979.OnboardingIntroCubit>(
      () => _i979.OnboardingIntroCubit(gh<_i670.QurafyPreferenceStore>()),
    );
    gh.factory<_i862.ZikirCounterCubit>(
      () => _i862.ZikirCounterCubit(gh<_i670.QurafyPreferenceStore>()),
    );
    gh.factory<_i874.GetGoldPricePerGramUseCase>(
      () => _i874.GetGoldPricePerGramUseCase(gh<_i712.GoldPriceRepository>()),
    );
    gh.factory<_i860.QuranAudioCubit>(
      () => _i860.QuranAudioCubit(gh<_i715.QuranAudioPlayerService>()),
    );
    gh.lazySingleton<_i1044.AnalyticsRepository>(
      () => _i425.AnalyticsRepositoryImpl(
        gh<_i965.AnalyticsRemoteDataSource>(),
        gh<_i427.QurafyInMemoryCacheManager>(),
      ),
    );
    gh.lazySingleton<_i107.AuthRemoteDataSource>(
      () => _i107.AuthRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i906.NotificationRemoteDataSource>(
      () => _i906.NotificationRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.factory<_i981.GetCachedPrayerScheduleUseCase>(
      () => _i981.GetCachedPrayerScheduleUseCase(
        gh<_i568.PrayerTimeRepository>(),
      ),
    );
    gh.factory<_i175.GetPrayerScheduleUseCase>(
      () => _i175.GetPrayerScheduleUseCase(gh<_i568.PrayerTimeRepository>()),
    );
    gh.factory<_i943.GetPrayerWeekScheduleUseCase>(
      () =>
          _i943.GetPrayerWeekScheduleUseCase(gh<_i568.PrayerTimeRepository>()),
    );
    gh.lazySingleton<_i188.SettingsRemoteDataSource>(
      () => _i188.SettingsRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i852.AuthLocalDataSource>(
      () => _i852.AuthLocalDataSourceImpl(
        gh<_i666.SecureStorageService>(),
        gh<_i460.SharedPreferences>(),
      ),
    );
    gh.lazySingleton<_i247.MilestoneRemoteDataSource>(
      () => _i247.MilestoneRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i801.HaidRemoteDataSource>(
      () => _i801.HaidRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i208.KhatamRemoteDataSource>(
      () => _i208.KhatamRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.factory<_i74.MediaSettingsCubit>(
      () => _i74.MediaSettingsCubit(
        gh<_i253.ChapterAudioPlayerService>(),
        gh<_i144.AmbientMediaService>(),
        gh<_i910.MediaSettingsRepository>(),
      ),
    );
    gh.lazySingleton<_i21.InspirationRemoteDataSource>(
      () => _i21.InspirationRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i994.QiblaRepository>(
      () => _i232.QiblaRepositoryImpl(
        gh<_i997.QiblaLocalDataSource>(),
        gh<_i491.QiblaCompassDataSource>(),
      ),
    );
    gh.factory<_i272.GetAdhanSettingsUseCase>(
      () => _i272.GetAdhanSettingsUseCase(gh<_i139.AdhanSettingsRepository>()),
    );
    gh.factory<_i315.SaveAdhanSettingsUseCase>(
      () => _i315.SaveAdhanSettingsUseCase(gh<_i139.AdhanSettingsRepository>()),
    );
    gh.lazySingleton<_i393.TafsirRemoteDataSource>(
      () => _i393.TafsirRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i652.KhatamRepository>(
      () => _i361.KhatamRepositoryImpl(
        gh<_i208.KhatamRemoteDataSource>(),
        gh<_i787.KhatamWidgetDataService>(),
        gh<_i427.QurafyInMemoryCacheManager>(),
      ),
    );
    gh.lazySingleton<_i194.ReminderRemoteDataSource>(
      () => _i194.ReminderRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.factory<_i905.ReadingSessionDraftBloc>(
      () => _i905.ReadingSessionDraftBloc(
        gh<_i437.LoadReadingSessionDraftUseCase>(),
        gh<_i827.SaveReadingSessionDraftUseCase>(),
        gh<_i812.ClearReadingSessionDraftUseCase>(),
      ),
    );
    gh.factory<_i563.OnboardingPermissionCubit>(
      () => _i563.OnboardingPermissionCubit(
        gh<_i665.OnboardingPermissionRepository>(),
      ),
    );
    gh.lazySingleton<_i542.SavedVersesRepository>(
      () => _i311.SavedVersesRepositoryImpl(
        gh<_i567.SavedVersesRemoteDataSource>(),
        gh<_i427.QurafyInMemoryCacheManager>(),
      ),
    );
    gh.lazySingleton<_i689.UserTimezoneRemoteDataSource>(
      () => _i689.UserTimezoneRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i504.MilestoneRepository>(
      () =>
          _i131.MilestoneRepositoryImpl(gh<_i247.MilestoneRemoteDataSource>()),
    );
    gh.lazySingleton<_i403.TafsirRepository>(
      () => _i898.TafsirRepositoryImpl(gh<_i393.TafsirRemoteDataSource>()),
    );
    gh.lazySingleton<_i896.WeeklyRecapRemoteDataSource>(
      () => _i896.WeeklyRecapRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.factory<_i89.CancelPlanUseCase>(
      () => _i89.CancelPlanUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i396.CreateKhatamPlanUseCase>(
      () => _i396.CreateKhatamPlanUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i448.CreateReadingSessionUseCase>(
      () => _i448.CreateReadingSessionUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i523.ExportKhatamArchivesUseCase>(
      () => _i523.ExportKhatamArchivesUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i142.GetActiveKhatamPlanUseCase>(
      () => _i142.GetActiveKhatamPlanUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i795.GetKhatamArchiveShareSummaryUseCase>(
      () => _i795.GetKhatamArchiveShareSummaryUseCase(
        gh<_i652.KhatamRepository>(),
      ),
    );
    gh.factory<_i1032.GetKhatamArchiveUseCase>(
      () => _i1032.GetKhatamArchiveUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i95.GetKhatamArchivesUseCase>(
      () => _i95.GetKhatamArchivesUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i519.GetPlanOverviewUseCase>(
      () => _i519.GetPlanOverviewUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i162.GetPlanSchedulesUseCase>(
      () => _i162.GetPlanSchedulesUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i927.GetTodayScheduleUseCase>(
      () => _i927.GetTodayScheduleUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i850.PausePlanUseCase>(
      () => _i850.PausePlanUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i214.RegeneratePlanUseCase>(
      () => _i214.RegeneratePlanUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i373.ResumePlanUseCase>(
      () => _i373.ResumePlanUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i329.WatchPlanCancelledUseCase>(
      () => _i329.WatchPlanCancelledUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i644.WatchPlanUpdatedUseCase>(
      () => _i644.WatchPlanUpdatedUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i969.WatchScheduleCompletedUseCase>(
      () => _i969.WatchScheduleCompletedUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.factory<_i550.WatchSessionCreatedUseCase>(
      () => _i550.WatchSessionCreatedUseCase(gh<_i652.KhatamRepository>()),
    );
    gh.lazySingleton<_i663.SubscriptionRemoteDataSource>(
      () => _i663.SubscriptionRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i590.ReflectionCipherService>(
      () => _i590.ReflectionCipherServiceImpl(gh<_i666.SecureStorageService>()),
    );
    gh.factory<_i268.MediaPlaybackCubit>(
      () => _i268.MediaPlaybackCubit(
        gh<_i253.ChapterAudioPlayerService>(),
        gh<_i144.AmbientMediaService>(),
        gh<_i910.MediaSettingsRepository>(),
      ),
    );
    gh.factory<_i167.ZakatBloc>(
      () => _i167.ZakatBloc(
        gh<_i319.CalculateZakatUseCase>(),
        gh<_i874.GetGoldPricePerGramUseCase>(),
      ),
    );
    gh.factory<_i303.ApplyFocusLockUseCase>(
      () => _i303.ApplyFocusLockUseCase(gh<_i732.FocusLockRepository>()),
    );
    gh.factory<_i1034.GetFocusLockConfigUseCase>(
      () => _i1034.GetFocusLockConfigUseCase(gh<_i732.FocusLockRepository>()),
    );
    gh.factory<_i42.GetFocusLockStatusUseCase>(
      () => _i42.GetFocusLockStatusUseCase(gh<_i732.FocusLockRepository>()),
    );
    gh.factory<_i261.OpenFocusLockPermissionSettingsUseCase>(
      () => _i261.OpenFocusLockPermissionSettingsUseCase(
        gh<_i732.FocusLockRepository>(),
      ),
    );
    gh.factory<_i363.PickFocusLockAppsUseCase>(
      () => _i363.PickFocusLockAppsUseCase(gh<_i732.FocusLockRepository>()),
    );
    gh.factory<_i360.ReconcileFocusLockUseCase>(
      () => _i360.ReconcileFocusLockUseCase(gh<_i732.FocusLockRepository>()),
    );
    gh.factory<_i701.ReleaseFocusLockUseCase>(
      () => _i701.ReleaseFocusLockUseCase(gh<_i732.FocusLockRepository>()),
    );
    gh.factory<_i84.RequestFocusLockAuthUseCase>(
      () => _i84.RequestFocusLockAuthUseCase(gh<_i732.FocusLockRepository>()),
    );
    gh.factory<_i1030.GetQiblaDirectionUseCase>(
      () => _i1030.GetQiblaDirectionUseCase(gh<_i994.QiblaRepository>()),
    );
    gh.factory<_i19.WatchCompassHeadingUseCase>(
      () => _i19.WatchCompassHeadingUseCase(gh<_i994.QiblaRepository>()),
    );
    gh.lazySingleton<_i96.WeeklyRecapRepository>(
      () => _i938.WeeklyRecapRepositoryImpl(
        gh<_i896.WeeklyRecapRemoteDataSource>(),
        gh<_i857.WeeklyRecapLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i402.KhatamGroupRemoteDataSource>(
      () => _i402.KhatamGroupRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.factory<_i237.GetAnalyticsUseCase>(
      () => _i237.GetAnalyticsUseCase(gh<_i1044.AnalyticsRepository>()),
    );
    gh.factory<_i379.RefreshAnalyticsUseCase>(
      () => _i379.RefreshAnalyticsUseCase(gh<_i1044.AnalyticsRepository>()),
    );
    gh.lazySingleton<_i115.HabitRemoteDataSource>(
      () => _i115.HabitRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i704.QuranRemoteDataSource>(
      () => _i704.QuranRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i674.SettingsRepository>(
      () => _i955.SettingsRepositoryImpl(gh<_i188.SettingsRemoteDataSource>()),
    );
    gh.factory<_i972.PlaybackHistoryCubit>(
      () => _i972.PlaybackHistoryCubit(gh<_i902.PlaybackHistoryRepository>()),
    );
    gh.lazySingleton<_i828.OnboardingProfileRepository>(
      () => _i232.OnboardingProfileRepositoryImpl(
        gh<_i67.OnboardingProfileLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i622.HaidRepository>(
      () => _i391.HaidRepositoryImpl(gh<_i801.HaidRemoteDataSource>()),
    );
    gh.factory<_i106.QiblaBloc>(
      () => _i106.QiblaBloc(
        gh<_i1030.GetQiblaDirectionUseCase>(),
        gh<_i19.WatchCompassHeadingUseCase>(),
      ),
    );
    gh.factory<_i839.FocusLockBloc>(
      () => _i839.FocusLockBloc(
        gh<_i1034.GetFocusLockConfigUseCase>(),
        gh<_i42.GetFocusLockStatusUseCase>(),
        gh<_i363.PickFocusLockAppsUseCase>(),
        gh<_i303.ApplyFocusLockUseCase>(),
        gh<_i701.ReleaseFocusLockUseCase>(),
        gh<_i360.ReconcileFocusLockUseCase>(),
        gh<_i261.OpenFocusLockPermissionSettingsUseCase>(),
      ),
    );
    gh.factory<_i806.PrayerTimeBloc>(
      () => _i806.PrayerTimeBloc(
        gh<_i175.GetPrayerScheduleUseCase>(),
        gh<_i855.UserProfileReader>(),
      ),
    );
    gh.factory<_i998.DecryptReflectionUseCase>(
      () => _i998.DecryptReflectionUseCase(gh<_i590.ReflectionCipherService>()),
    );
    gh.lazySingleton<_i488.ReminderRepository>(
      () => _i946.ReminderRepositoryImpl(
        gh<_i194.ReminderRemoteDataSource>(),
        gh<_i427.QurafyInMemoryCacheManager>(),
      ),
    );
    gh.factory<_i850.KhatamArchiveBloc>(
      () => _i850.KhatamArchiveBloc(
        gh<_i95.GetKhatamArchivesUseCase>(),
        gh<_i1032.GetKhatamArchiveUseCase>(),
        gh<_i523.ExportKhatamArchivesUseCase>(),
        gh<_i795.GetKhatamArchiveShareSummaryUseCase>(),
      ),
    );
    gh.lazySingleton<_i931.InspirationRepository>(
      () => _i547.InspirationRepositoryImpl(
        gh<_i21.InspirationRemoteDataSource>(),
        gh<_i427.QurafyInMemoryCacheManager>(),
      ),
    );
    gh.lazySingleton<_i579.HabitRepository>(
      () => _i951.HabitRepositoryImpl(gh<_i115.HabitRemoteDataSource>()),
    );
    gh.factory<_i29.GetTafsirUseCase>(
      () => _i29.GetTafsirUseCase(gh<_i403.TafsirRepository>()),
    );
    gh.lazySingleton<_i378.CreateBookmarkUseCase>(
      () => _i378.CreateBookmarkUseCase(gh<_i542.SavedVersesRepository>()),
    );
    gh.lazySingleton<_i559.DeleteSavedVerseByVerseUseCase>(
      () => _i559.DeleteSavedVerseByVerseUseCase(
        gh<_i542.SavedVersesRepository>(),
      ),
    );
    gh.lazySingleton<_i975.DeleteSavedVerseUseCase>(
      () => _i975.DeleteSavedVerseUseCase(gh<_i542.SavedVersesRepository>()),
    );
    gh.lazySingleton<_i918.GetSavedVersesUseCase>(
      () => _i918.GetSavedVersesUseCase(gh<_i542.SavedVersesRepository>()),
    );
    gh.lazySingleton<_i948.GetSurahSavedStatusUseCase>(
      () => _i948.GetSurahSavedStatusUseCase(gh<_i542.SavedVersesRepository>()),
    );
    gh.lazySingleton<_i258.ToggleFavoriteUseCase>(
      () => _i258.ToggleFavoriteUseCase(gh<_i542.SavedVersesRepository>()),
    );
    gh.lazySingleton<_i903.UpdateBookmarkNoteUseCase>(
      () => _i903.UpdateBookmarkNoteUseCase(gh<_i542.SavedVersesRepository>()),
    );
    gh.lazySingleton<_i989.KhatamGroupRepository>(
      () => _i57.KhatamGroupRepositoryImpl(
        gh<_i402.KhatamGroupRemoteDataSource>(),
        gh<_i189.KhatamGroupWidgetDataService>(),
      ),
    );
    gh.lazySingleton<_i498.QuranRepository>(
      () => _i82.QuranRepositoryImpl(
        gh<_i704.QuranRemoteDataSource>(),
        gh<_i109.QuranCacheManager>(),
        gh<_i167.ReciterChapterTracksLocalDataSource>(),
      ),
    );
    gh.factory<_i828.KhatamPlanBloc>(
      () => _i828.KhatamPlanBloc(
        gh<_i519.GetPlanOverviewUseCase>(),
        gh<_i162.GetPlanSchedulesUseCase>(),
        gh<_i396.CreateKhatamPlanUseCase>(),
        gh<_i214.RegeneratePlanUseCase>(),
        gh<_i850.PausePlanUseCase>(),
        gh<_i373.ResumePlanUseCase>(),
        gh<_i89.CancelPlanUseCase>(),
        gh<_i969.WatchScheduleCompletedUseCase>(),
        gh<_i329.WatchPlanCancelledUseCase>(),
        gh<_i644.WatchPlanUpdatedUseCase>(),
        gh<_i550.WatchSessionCreatedUseCase>(),
        gh<_i569.SystemNotificationPresenter>(),
        gh<_i637.KhatamNotificationCenter>(),
      ),
    );
    gh.lazySingleton<_i377.UserTimezoneRepository>(
      () => _i1046.UserTimezoneRepositoryImpl(
        gh<_i689.UserTimezoneRemoteDataSource>(),
      ),
    );
    gh.factory<_i206.CreateHaidPeriodUseCase>(
      () => _i206.CreateHaidPeriodUseCase(gh<_i622.HaidRepository>()),
    );
    gh.factory<_i316.DeleteHaidPeriodUseCase>(
      () => _i316.DeleteHaidPeriodUseCase(gh<_i622.HaidRepository>()),
    );
    gh.factory<_i396.EndHaidPeriodUseCase>(
      () => _i396.EndHaidPeriodUseCase(gh<_i622.HaidRepository>()),
    );
    gh.factory<_i899.GetHaidPeriodsUseCase>(
      () => _i899.GetHaidPeriodsUseCase(gh<_i622.HaidRepository>()),
    );
    gh.factory<_i389.GetHaidSummaryUseCase>(
      () => _i389.GetHaidSummaryUseCase(gh<_i622.HaidRepository>()),
    );
    gh.factory<_i726.UpdateHaidPeriodUseCase>(
      () => _i726.UpdateHaidPeriodUseCase(gh<_i622.HaidRepository>()),
    );
    gh.lazySingleton<_i630.NotificationRepository>(
      () => _i407.NotificationRepositoryImpl(
        gh<_i906.NotificationRemoteDataSource>(),
        gh<_i427.QurafyInMemoryCacheManager>(),
      ),
    );
    gh.factory<_i754.GetMilestonesUseCase>(
      () => _i754.GetMilestonesUseCase(gh<_i504.MilestoneRepository>()),
    );
    gh.factory<_i1064.GetSettingsUseCase>(
      () => _i1064.GetSettingsUseCase(gh<_i674.SettingsRepository>()),
    );
    gh.factory<_i932.UpdateSettingsUseCase>(
      () => _i932.UpdateSettingsUseCase(gh<_i674.SettingsRepository>()),
    );
    gh.lazySingleton<_i588.UserProfileCubit>(
      () => _i588.UserProfileCubit(
        gh<_i1064.GetSettingsUseCase>(),
        gh<_i932.UpdateSettingsUseCase>(),
      ),
    );
    gh.factory<_i585.SettingsBloc>(
      () => _i585.SettingsBloc(
        gh<_i1064.GetSettingsUseCase>(),
        gh<_i932.UpdateSettingsUseCase>(),
      ),
    );
    gh.lazySingleton<_i185.SubscriptionRepository>(
      () => _i331.SubscriptionRepositoryImpl(
        gh<_i663.SubscriptionRemoteDataSource>(),
        gh<_i289.EntitlementLocalDataSource>(),
      ),
    );
    gh.factory<_i492.ActivateHaidTrackerUseCase>(
      () => _i492.ActivateHaidTrackerUseCase(
        gh<_i1064.GetSettingsUseCase>(),
        gh<_i932.UpdateSettingsUseCase>(),
        gh<_i206.CreateHaidPeriodUseCase>(),
      ),
    );
    gh.factory<_i70.AnalyticsBloc>(
      () => _i70.AnalyticsBloc(
        gh<_i237.GetAnalyticsUseCase>(),
        gh<_i379.RefreshAnalyticsUseCase>(),
      ),
    );
    gh.factory<_i913.GetNotificationPreferencesUseCase>(
      () => _i913.GetNotificationPreferencesUseCase(
        gh<_i630.NotificationRepository>(),
      ),
    );
    gh.factory<_i483.GetNotificationsUseCase>(
      () => _i483.GetNotificationsUseCase(gh<_i630.NotificationRepository>()),
    );
    gh.factory<_i646.GetUnreadCountUseCase>(
      () => _i646.GetUnreadCountUseCase(gh<_i630.NotificationRepository>()),
    );
    gh.factory<_i973.MarkAllReadUseCase>(
      () => _i973.MarkAllReadUseCase(gh<_i630.NotificationRepository>()),
    );
    gh.factory<_i739.MarkNotificationReadUseCase>(
      () =>
          _i739.MarkNotificationReadUseCase(gh<_i630.NotificationRepository>()),
    );
    gh.factory<_i187.UpdateNotificationPreferencesUseCase>(
      () => _i187.UpdateNotificationPreferencesUseCase(
        gh<_i630.NotificationRepository>(),
      ),
    );
    gh.factory<_i414.NotificationPushBloc>(
      () => _i414.NotificationPushBloc(
        gh<_i491.SystemPushNotificationService>(),
        gh<_i569.SystemNotificationPresenter>(),
        gh<_i739.MarkNotificationReadUseCase>(),
        gh<_i187.UpdateNotificationPreferencesUseCase>(),
      ),
    );
    gh.lazySingleton<_i606.HaidCubit>(
      () => _i606.HaidCubit(
        gh<_i899.GetHaidPeriodsUseCase>(),
        gh<_i389.GetHaidSummaryUseCase>(),
        gh<_i206.CreateHaidPeriodUseCase>(),
        gh<_i726.UpdateHaidPeriodUseCase>(),
        gh<_i316.DeleteHaidPeriodUseCase>(),
        gh<_i492.ActivateHaidTrackerUseCase>(),
        gh<_i396.EndHaidPeriodUseCase>(),
        gh<_i419.HaidNotificationCenter>(),
      ),
    );
    gh.factory<_i782.GetGroupRelaySlotVersesUseCase>(
      () => _i782.GetGroupRelaySlotVersesUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i34.CreateHabitUseCase>(
      () => _i34.CreateHabitUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i123.DeleteHabitUseCase>(
      () => _i123.DeleteHabitUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i215.GetHabitsUseCase>(
      () => _i215.GetHabitsUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i513.SetHabitEntryUseCase>(
      () => _i513.SetHabitEntryUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i226.SetHabitPinnedUseCase>(
      () => _i226.SetHabitPinnedUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i703.SetPrayerDoneUseCase>(
      () => _i703.SetPrayerDoneUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i937.UpdateHabitUseCase>(
      () => _i937.UpdateHabitUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i112.WatchHabitCreatedUseCase>(
      () => _i112.WatchHabitCreatedUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i121.WatchHabitDeletedUseCase>(
      () => _i121.WatchHabitDeletedUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i856.WatchHabitEntryChangedUseCase>(
      () => _i856.WatchHabitEntryChangedUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i969.WatchHabitUpdatedUseCase>(
      () => _i969.WatchHabitUpdatedUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i481.WatchPrayerDoneChangedUseCase>(
      () => _i481.WatchPrayerDoneChangedUseCase(gh<_i579.HabitRepository>()),
    );
    gh.factory<_i649.AcknowledgeEntitlementTrophiesUseCase>(
      () => _i649.AcknowledgeEntitlementTrophiesUseCase(
        gh<_i185.SubscriptionRepository>(),
      ),
    );
    gh.factory<_i489.GetSubscriptionHistoryUseCase>(
      () => _i489.GetSubscriptionHistoryUseCase(
        gh<_i185.SubscriptionRepository>(),
      ),
    );
    gh.factory<_i623.GetSubscriptionPlansUseCase>(
      () =>
          _i623.GetSubscriptionPlansUseCase(gh<_i185.SubscriptionRepository>()),
    );
    gh.factory<_i251.ResolveEntitlementUseCase>(
      () => _i251.ResolveEntitlementUseCase(gh<_i185.SubscriptionRepository>()),
    );
    gh.factory<_i278.VerifyPurchaseUseCase>(
      () => _i278.VerifyPurchaseUseCase(gh<_i185.SubscriptionRepository>()),
    );
    gh.factory<_i329.DisableRemindersUseCase>(
      () => _i329.DisableRemindersUseCase(gh<_i488.ReminderRepository>()),
    );
    gh.factory<_i19.GetRemindersUseCase>(
      () => _i19.GetRemindersUseCase(gh<_i488.ReminderRepository>()),
    );
    gh.factory<_i403.ReadCachedRemindersUseCase>(
      () => _i403.ReadCachedRemindersUseCase(gh<_i488.ReminderRepository>()),
    );
    gh.factory<_i684.RecordReminderOpenedUseCase>(
      () => _i684.RecordReminderOpenedUseCase(gh<_i488.ReminderRepository>()),
    );
    gh.factory<_i471.RegisterDeviceUseCase>(
      () => _i471.RegisterDeviceUseCase(gh<_i488.ReminderRepository>()),
    );
    gh.factory<_i234.UnregisterDeviceUseCase>(
      () => _i234.UnregisterDeviceUseCase(gh<_i488.ReminderRepository>()),
    );
    gh.factory<_i688.UpdateRemindersUseCase>(
      () => _i688.UpdateRemindersUseCase(gh<_i488.ReminderRepository>()),
    );
    gh.factory<_i728.WatchRemindersUseCase>(
      () => _i728.WatchRemindersUseCase(gh<_i488.ReminderRepository>()),
    );
    gh.factory<_i1003.GetInspirationCategoriesUseCase>(
      () => _i1003.GetInspirationCategoriesUseCase(
        gh<_i931.InspirationRepository>(),
      ),
    );
    gh.factory<_i253.GetInspirationCategoryUseCase>(
      () => _i253.GetInspirationCategoryUseCase(
        gh<_i931.InspirationRepository>(),
      ),
    );
    gh.factory<_i885.SavedVersesBloc>(
      () => _i885.SavedVersesBloc(
        gh<_i918.GetSavedVersesUseCase>(),
        gh<_i948.GetSurahSavedStatusUseCase>(),
        gh<_i258.ToggleFavoriteUseCase>(),
        gh<_i378.CreateBookmarkUseCase>(),
        gh<_i559.DeleteSavedVerseByVerseUseCase>(),
        gh<_i903.UpdateBookmarkNoteUseCase>(),
        gh<_i975.DeleteSavedVerseUseCase>(),
      ),
    );
    gh.factory<_i727.InspirationCategoriesCubit>(
      () => _i727.InspirationCategoriesCubit(
        gh<_i1003.GetInspirationCategoriesUseCase>(),
      ),
    );
    gh.factory<_i856.NotificationListBloc>(
      () => _i856.NotificationListBloc(
        gh<_i483.GetNotificationsUseCase>(),
        gh<_i739.MarkNotificationReadUseCase>(),
        gh<_i973.MarkAllReadUseCase>(),
      ),
    );
    gh.factory<_i1004.GetReadingSessionsUseCase>(
      () => _i1004.GetReadingSessionsUseCase(
        gh<_i652.KhatamRepository>(),
        gh<_i989.KhatamGroupRepository>(),
      ),
    );
    gh.factory<_i206.GetScheduleShareSummaryUseCase>(
      () => _i206.GetScheduleShareSummaryUseCase(
        gh<_i652.KhatamRepository>(),
        gh<_i989.KhatamGroupRepository>(),
      ),
    );
    gh.factory<_i628.InspirationDetailCubit>(
      () => _i628.InspirationDetailCubit(
        gh<_i253.GetInspirationCategoryUseCase>(),
      ),
    );
    gh.factory<_i140.ReminderPushBloc>(
      () => _i140.ReminderPushBloc(
        gh<_i471.RegisterDeviceUseCase>(),
        gh<_i684.RecordReminderOpenedUseCase>(),
        gh<_i329.DisableRemindersUseCase>(),
        gh<_i774.ReminderPushNotificationService>(),
        gh<_i829.ReminderNotificationPresenter>(),
      ),
    );
    gh.factory<_i1050.NotificationPreferencesBloc>(
      () => _i1050.NotificationPreferencesBloc(
        gh<_i913.GetNotificationPreferencesUseCase>(),
        gh<_i187.UpdateNotificationPreferencesUseCase>(),
      ),
    );
    gh.factory<_i809.SubscriptionPlansCubit>(
      () =>
          _i809.SubscriptionPlansCubit(gh<_i623.GetSubscriptionPlansUseCase>()),
    );
    gh.factory<_i872.GetAyahAudioUrlUseCase>(
      () => _i872.GetAyahAudioUrlUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i875.GetCachedMushafPageUseCase>(
      () => _i875.GetCachedMushafPageUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i387.GetChapterVersesUseCase>(
      () => _i387.GetChapterVersesUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i658.GetChaptersUseCase>(
      () => _i658.GetChaptersUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i708.GetJuzListUseCase>(
      () => _i708.GetJuzListUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i484.GetJuzVersesUseCase>(
      () => _i484.GetJuzVersesUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i951.GetMushafPageUseCase>(
      () => _i951.GetMushafPageUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i126.GetQuranMetadataUseCase>(
      () => _i126.GetQuranMetadataUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i703.GetRecitationsUseCase>(
      () => _i703.GetRecitationsUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i494.GetReciterChapterTracksUseCase>(
      () => _i494.GetReciterChapterTracksUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i1018.GetScheduleVersesUseCase>(
      () => _i1018.GetScheduleVersesUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i300.CreateGroupReadingSessionUseCase>(
      () => _i300.CreateGroupReadingSessionUseCase(
        gh<_i989.KhatamGroupRepository>(),
      ),
    );
    gh.factory<_i292.CreateGroupUseCase>(
      () => _i292.CreateGroupUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i246.DeleteGroupUseCase>(
      () => _i246.DeleteGroupUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i678.GetGroupAnalyticsUseCase>(
      () => _i678.GetGroupAnalyticsUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i310.GetGroupDetailUseCase>(
      () => _i310.GetGroupDetailUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i561.GetGroupRelaySlotsUseCase>(
      () => _i561.GetGroupRelaySlotsUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i789.GetMemberRelayAnalyticsUseCase>(
      () => _i789.GetMemberRelayAnalyticsUseCase(
        gh<_i989.KhatamGroupRepository>(),
      ),
    );
    gh.factory<_i315.GetMyGroupUseCase>(
      () => _i315.GetMyGroupUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i637.GetGroupHistoryUseCase>(
      () => _i637.GetGroupHistoryUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i637.GetGroupHistoryDetailUseCase>(
      () =>
          _i637.GetGroupHistoryDetailUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i796.GetMyInvitationsUseCase>(
      () => _i796.GetMyInvitationsUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i796.AcceptGroupInvitationUseCase>(
      () =>
          _i796.AcceptGroupInvitationUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i796.RejectGroupInvitationUseCase>(
      () =>
          _i796.RejectGroupInvitationUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i182.GetGroupInviteUseCase>(
      () => _i182.GetGroupInviteUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i182.CloseGroupInviteUseCase>(
      () => _i182.CloseGroupInviteUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i182.ReopenGroupInviteUseCase>(
      () => _i182.ReopenGroupInviteUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i1040.JoinGroupUseCase>(
      () => _i1040.JoinGroupUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i965.LeaveGroupUseCase>(
      () => _i965.LeaveGroupUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i840.RegenerateGroupRelaySlotsUseCase>(
      () => _i840.RegenerateGroupRelaySlotsUseCase(
        gh<_i989.KhatamGroupRepository>(),
      ),
    );
    gh.factory<_i501.RestoreGroupUseCase>(
      () => _i501.RestoreGroupUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i605.SearchGroupUsersUseCase>(
      () => _i605.SearchGroupUsersUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i873.SetGroupConsentUseCase>(
      () => _i873.SetGroupConsentUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i538.StartGroupUseCase>(
      () => _i538.StartGroupUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i936.TakeRelaySlotUseCase>(
      () => _i936.TakeRelaySlotUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i860.UpdateGroupUseCase>(
      () => _i860.UpdateGroupUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i1003.WatchGroupChangedUseCase>(
      () => _i1003.WatchGroupChangedUseCase(gh<_i989.KhatamGroupRepository>()),
    );
    gh.factory<_i33.WatchGroupSessionCreatedUseCase>(
      () => _i33.WatchGroupSessionCreatedUseCase(
        gh<_i989.KhatamGroupRepository>(),
      ),
    );
    gh.factory<_i77.MilestoneCubit>(
      () => _i77.MilestoneCubit(gh<_i754.GetMilestonesUseCase>()),
    );
    gh.factory<_i136.ReaderBloc>(
      () => _i136.ReaderBloc(
        gh<_i387.GetChapterVersesUseCase>(),
        gh<_i484.GetJuzVersesUseCase>(),
        gh<_i1018.GetScheduleVersesUseCase>(),
        gh<_i782.GetGroupRelaySlotVersesUseCase>(),
      ),
    );
    gh.factory<_i82.NotificationBadgeBloc>(
      () => _i82.NotificationBadgeBloc(
        gh<_i646.GetUnreadCountUseCase>(),
        gh<_i630.NotificationRepository>(),
      ),
    );
    gh.factory<_i588.MyGroupBloc>(
      () => _i588.MyGroupBloc(
        gh<_i315.GetMyGroupUseCase>(),
        gh<_i292.CreateGroupUseCase>(),
        gh<_i1040.JoinGroupUseCase>(),
        gh<_i965.LeaveGroupUseCase>(),
      ),
    );
    gh.factory<_i357.TafsirBloc>(
      () => _i357.TafsirBloc(gh<_i29.GetTafsirUseCase>()),
    );
    gh.lazySingleton<_i740.CalendarRepository>(
      () => _i965.CalendarRepositoryImpl(
        gh<_i259.CalendarRemoteDataSource>(),
        gh<_i427.QurafyInMemoryCacheManager>(),
        gh<_i579.HabitRepository>(),
      ),
    );
    gh.lazySingleton<_i752.HaidStatusReader>(
      () => haidModule.haidStatusReader(gh<_i606.HaidCubit>()),
    );
    gh.factory<_i556.UpdateUserTimezoneUseCase>(
      () => _i556.UpdateUserTimezoneUseCase(gh<_i377.UserTimezoneRepository>()),
    );
    gh.factory<_i216.GroupReadingSessionBloc>(
      () => _i216.GroupReadingSessionBloc(
        gh<_i300.CreateGroupReadingSessionUseCase>(),
      ),
    );
    gh.lazySingleton<_i787.AuthRepository>(
      () => _i153.AuthRepositoryImpl(
        gh<_i692.FirebaseAuthRemoteDataSource>(),
        gh<_i107.AuthRemoteDataSource>(),
        gh<_i852.AuthLocalDataSource>(),
        gh<_i488.ReminderRepository>(),
        gh<_i630.NotificationRepository>(),
        gh<_i845.BasePushNotificationService>(),
      ),
    );
    gh.factory<_i708.GroupHistoryBloc>(
      () => _i708.GroupHistoryBloc(gh<_i637.GetGroupHistoryUseCase>()),
    );
    gh.factoryParam<_i221.GroupDetailBloc, String, dynamic>(
      (param1, _) => _i221.GroupDetailBloc(
        param1,
        gh<_i310.GetGroupDetailUseCase>(),
        gh<_i561.GetGroupRelaySlotsUseCase>(),
        gh<_i538.StartGroupUseCase>(),
        gh<_i936.TakeRelaySlotUseCase>(),
        gh<_i840.RegenerateGroupRelaySlotsUseCase>(),
        gh<_i860.UpdateGroupUseCase>(),
        gh<_i873.SetGroupConsentUseCase>(),
        gh<_i501.RestoreGroupUseCase>(),
        gh<_i246.DeleteGroupUseCase>(),
        gh<_i273.RelaySlotTakeNotifier>(),
        gh<_i33.WatchGroupSessionCreatedUseCase>(),
        gh<_i1003.WatchGroupChangedUseCase>(),
      ),
    );
    gh.factory<_i540.ShareCardSessionCubit>(
      () => _i540.ShareCardSessionCubit(
        gh<_i206.GetScheduleShareSummaryUseCase>(),
      ),
    );
    gh.factoryParam<
      _i70.GroupMemberAnalyticsBloc,
      _i70.GroupMemberAnalyticsParams,
      dynamic
    >(
      (param, _) => _i70.GroupMemberAnalyticsBloc(
        param,
        gh<_i789.GetMemberRelayAnalyticsUseCase>(),
      ),
    );
    gh.factoryParam<_i800.ManageInviteBloc, String, dynamic>(
      (param1, _) => _i800.ManageInviteBloc(
        param1,
        gh<_i182.GetGroupInviteUseCase>(),
        gh<_i182.CloseGroupInviteUseCase>(),
        gh<_i182.ReopenGroupInviteUseCase>(),
      ),
    );
    gh.factoryParam<_i245.GroupAnalyticsBloc, String, dynamic>(
      (param1, _) => _i245.GroupAnalyticsBloc(
        param1,
        gh<_i678.GetGroupAnalyticsUseCase>(),
        gh<_i33.WatchGroupSessionCreatedUseCase>(),
      ),
    );
    gh.lazySingleton<_i855.UserProfileReader>(
      () => settingsModule.userProfileReader(gh<_i588.UserProfileCubit>()),
    );
    gh.factory<_i489.CheckAuthStatusUseCase>(
      () => _i489.CheckAuthStatusUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i75.GetCurrentUserUseCase>(
      () => _i75.GetCurrentUserUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i1014.SignInWithGoogleUseCase>(
      () => _i1014.SignInWithGoogleUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i122.HabitTrackerBloc>(
      () => _i122.HabitTrackerBloc(
        gh<_i215.GetHabitsUseCase>(),
        gh<_i703.SetPrayerDoneUseCase>(),
        gh<_i34.CreateHabitUseCase>(),
        gh<_i937.UpdateHabitUseCase>(),
        gh<_i513.SetHabitEntryUseCase>(),
        gh<_i226.SetHabitPinnedUseCase>(),
        gh<_i363.SyncHabitRemindersUseCase>(),
        gh<_i123.DeleteHabitUseCase>(),
        gh<_i175.GetPrayerScheduleUseCase>(),
        gh<_i981.GetCachedPrayerScheduleUseCase>(),
      ),
    );
    gh.factoryParam<_i632.GroupPrivacyBloc, String, dynamic>(
      (param1, _) =>
          _i632.GroupPrivacyBloc(param1, gh<_i873.SetGroupConsentUseCase>()),
    );
    gh.factoryParam<_i415.GroupSettingsBloc, String, dynamic>(
      (param1, _) =>
          _i415.GroupSettingsBloc(param1, gh<_i860.UpdateGroupUseCase>()),
    );
    gh.factory<_i201.ReminderSettingsBloc>(
      () => _i201.ReminderSettingsBloc(
        gh<_i19.GetRemindersUseCase>(),
        gh<_i688.UpdateRemindersUseCase>(),
        gh<_i403.ReadCachedRemindersUseCase>(),
        gh<_i728.WatchRemindersUseCase>(),
      ),
    );
    gh.factory<_i397.GetWeeklyRecapUseCase>(
      () => _i397.GetWeeklyRecapUseCase(
        gh<_i96.WeeklyRecapRepository>(),
        gh<_i590.ReflectionCipherService>(),
        gh<_i75.GetCurrentUserUseCase>(),
      ),
    );
    gh.factory<_i419.GroupInvitationsBloc>(
      () => _i419.GroupInvitationsBloc(
        gh<_i796.GetMyInvitationsUseCase>(),
        gh<_i796.AcceptGroupInvitationUseCase>(),
        gh<_i796.RejectGroupInvitationUseCase>(),
      ),
    );
    gh.factory<_i17.MushafPageCubit>(
      () => _i17.MushafPageCubit(
        gh<_i951.GetMushafPageUseCase>(),
        gh<_i875.GetCachedMushafPageUseCase>(),
      ),
    );
    gh.factory<_i120.UserSearchBloc>(
      () => _i120.UserSearchBloc(gh<_i605.SearchGroupUsersUseCase>()),
    );
    gh.factory<_i1067.ReadingSessionsCubit>(
      () => _i1067.ReadingSessionsCubit(gh<_i1004.GetReadingSessionsUseCase>()),
    );
    gh.factory<_i245.SyncDeviceTimezoneUseCase>(
      () => _i245.SyncDeviceTimezoneUseCase(
        gh<_i791.ResolveDeviceTimezoneUseCase>(),
        gh<_i556.UpdateUserTimezoneUseCase>(),
      ),
    );
    gh.factory<_i711.LogoutUseCase>(
      () => _i711.LogoutUseCase(
        gh<_i787.AuthRepository>(),
        gh<_i652.KhatamRepository>(),
        gh<_i185.SubscriptionRepository>(),
        gh<_i787.KhatamWidgetDataService>(),
        gh<_i189.KhatamGroupWidgetDataService>(),
        gh<_i982.VerifiedPurchaseTokenStore>(),
      ),
    );
    gh.factory<_i930.SurahListBloc>(
      () => _i930.SurahListBloc(
        gh<_i658.GetChaptersUseCase>(),
        gh<_i708.GetJuzListUseCase>(),
      ),
    );
    gh.factory<_i672.RecitersCubit>(
      () => _i672.RecitersCubit(gh<_i703.GetRecitationsUseCase>()),
    );
    gh.factoryParam<_i708.GroupHistoryDetailBloc, String, dynamic>(
      (param1, _) => _i708.GroupHistoryDetailBloc(
        param1,
        gh<_i637.GetGroupHistoryDetailUseCase>(),
        gh<_i246.DeleteGroupUseCase>(),
      ),
    );
    gh.factory<_i406.MediaCatalogCubit>(
      () => _i406.MediaCatalogCubit(
        gh<_i703.GetRecitationsUseCase>(),
        gh<_i494.GetReciterChapterTracksUseCase>(),
      ),
    );
    gh.lazySingleton<_i533.PurchaseReconciler>(
      () => _i533.PurchaseReconciler(
        gh<_i9.BillingService>(),
        gh<_i278.VerifyPurchaseUseCase>(),
        gh<_i982.VerifiedPurchaseTokenStore>(),
        gh<_i75.GetCurrentUserUseCase>(),
      ),
    );
    gh.factoryParam<_i695.GroupRotationBoardBloc, String, dynamic>(
      (param1, _) => _i695.GroupRotationBoardBloc(
        param1,
        gh<_i561.GetGroupRelaySlotsUseCase>(),
        gh<_i936.TakeRelaySlotUseCase>(),
        gh<_i840.RegenerateGroupRelaySlotsUseCase>(),
        gh<_i273.RelaySlotTakeNotifier>(),
      ),
    );
    gh.factory<_i74.GetCalendarMonthUseCase>(
      () => _i74.GetCalendarMonthUseCase(gh<_i740.CalendarRepository>()),
    );
    gh.factory<_i74.GetCalendarWeekUseCase>(
      () => _i74.GetCalendarWeekUseCase(gh<_i740.CalendarRepository>()),
    );
    gh.factory<_i74.GetCalendarDayUseCase>(
      () => _i74.GetCalendarDayUseCase(gh<_i740.CalendarRepository>()),
    );
    gh.factory<_i202.HomeBloc>(
      () => _i202.HomeBloc(
        gh<_i142.GetActiveKhatamPlanUseCase>(),
        gh<_i969.WatchScheduleCompletedUseCase>(),
        gh<_i329.WatchPlanCancelledUseCase>(),
        gh<_i644.WatchPlanUpdatedUseCase>(),
        gh<_i550.WatchSessionCreatedUseCase>(),
        gh<_i315.GetMyGroupUseCase>(),
        gh<_i1003.WatchGroupChangedUseCase>(),
        gh<_i215.GetHabitsUseCase>(),
        gh<_i703.SetPrayerDoneUseCase>(),
        gh<_i513.SetHabitEntryUseCase>(),
        gh<_i112.WatchHabitCreatedUseCase>(),
        gh<_i856.WatchHabitEntryChangedUseCase>(),
        gh<_i481.WatchPrayerDoneChangedUseCase>(),
        gh<_i969.WatchHabitUpdatedUseCase>(),
        gh<_i121.WatchHabitDeletedUseCase>(),
        gh<_i363.SyncHabitRemindersUseCase>(),
        gh<_i74.GetCalendarMonthUseCase>(),
        gh<_i74.GetCalendarDayUseCase>(),
        gh<_i623.SyncDailyVerseWidgetUseCase>(),
      ),
    );
    gh.factory<_i639.WeeklyRecapCubit>(
      () => _i639.WeeklyRecapCubit(
        gh<_i397.GetWeeklyRecapUseCase>(),
        gh<_i96.WeeklyRecapRepository>(),
      ),
    );
    gh.factory<_i833.PurchaseCubit>(
      () => _i833.PurchaseCubit(
        gh<_i9.BillingService>(),
        gh<_i533.PurchaseReconciler>(),
        gh<_i75.GetCurrentUserUseCase>(),
      ),
    );
    gh.factory<_i545.IsOnboardingProfileDoneUseCase>(
      () => _i545.IsOnboardingProfileDoneUseCase(
        gh<_i828.OnboardingProfileRepository>(),
        gh<_i75.GetCurrentUserUseCase>(),
      ),
    );
    gh.factory<_i754.MarkOnboardingProfileDoneUseCase>(
      () => _i754.MarkOnboardingProfileDoneUseCase(
        gh<_i828.OnboardingProfileRepository>(),
        gh<_i75.GetCurrentUserUseCase>(),
      ),
    );
    gh.factory<_i442.SplashBloc>(
      () => _i442.SplashBloc(
        gh<_i126.GetQuranMetadataUseCase>(),
        gh<_i489.CheckAuthStatusUseCase>(),
        gh<_i75.GetCurrentUserUseCase>(),
        gh<_i666.SecureStorageService>(),
      ),
    );
    gh.singleton<_i797.AuthBloc>(
      () => _i797.AuthBloc(
        gh<_i489.CheckAuthStatusUseCase>(),
        gh<_i75.GetCurrentUserUseCase>(),
        gh<_i1014.SignInWithGoogleUseCase>(),
        gh<_i711.LogoutUseCase>(),
        gh<_i427.QurafyInMemoryCacheManager>(),
      ),
    );
    gh.factory<_i157.EntitlementCubit>(
      () => _i157.EntitlementCubit(
        gh<_i251.ResolveEntitlementUseCase>(),
        gh<_i75.GetCurrentUserUseCase>(),
      ),
    );
    gh.factory<_i11.CalendarBloc>(
      () => _i11.CalendarBloc(
        gh<_i74.GetCalendarMonthUseCase>(),
        gh<_i74.GetCalendarWeekUseCase>(),
        gh<_i74.GetCalendarDayUseCase>(),
        gh<_i513.SetHabitEntryUseCase>(),
      ),
    );
    gh.lazySingleton<_i765.PrayerAlarmScheduler>(
      () => _i92.PrayerAlarmLocalDataSource(gh<_i855.UserProfileReader>()),
    );
    gh.factory<_i476.CompleteScheduleUseCase>(
      () => _i476.CompleteScheduleUseCase(
        gh<_i652.KhatamRepository>(),
        gh<_i590.ReflectionCipherService>(),
        gh<_i75.GetCurrentUserUseCase>(),
      ),
    );
    gh.factory<_i917.SyncPrayerAlarmsUseCase>(
      () => _i917.SyncPrayerAlarmsUseCase(
        gh<_i568.PrayerTimeRepository>(),
        gh<_i765.PrayerAlarmScheduler>(),
        gh<_i752.HaidStatusReader>(),
      ),
    );
    gh.factory<_i78.TodayScheduleBloc>(
      () => _i78.TodayScheduleBloc(
        gh<_i927.GetTodayScheduleUseCase>(),
        gh<_i476.CompleteScheduleUseCase>(),
        gh<_i448.CreateReadingSessionUseCase>(),
      ),
    );
    gh.factory<_i260.AdhanBloc>(
      () => _i260.AdhanBloc(
        gh<_i272.GetAdhanSettingsUseCase>(),
        gh<_i315.SaveAdhanSettingsUseCase>(),
        gh<_i917.SyncPrayerAlarmsUseCase>(),
        gh<_i943.GetPrayerWeekScheduleUseCase>(),
        gh<_i765.PrayerAlarmScheduler>(),
        gh<_i289.AdhanAudioService>(),
        gh<_i290.ChapterAudioHandler>(),
      ),
    );
    gh.factory<_i320.OnboardingProfileCubit>(
      () => _i320.OnboardingProfileCubit(
        gh<_i545.IsOnboardingProfileDoneUseCase>(),
        gh<_i754.MarkOnboardingProfileDoneUseCase>(),
        gh<_i588.UserProfileCubit>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i291.RegisterModule {}

class _$HaidModule extends _i725.HaidModule {}

class _$SettingsModule extends _i407.SettingsModule {}
