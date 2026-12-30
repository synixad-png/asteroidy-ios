"""Package original iOS ARM64 NativeAOT object + official native runtime.
This does not link an IPA or claim Xcode/device compatibility."""
from pathlib import Path
import os,subprocess
p=Path(__file__).resolve().parent
r=p/'ios_aot_runtime/runtimes/ios-arm64/native'
ar=p/'swift/usr/bin/llvm-ar';nm=p/'swift/usr/bin/llvm-nm'
out=p.parent/'ios_candidate/NativeNP1160';out.mkdir(exist_ok=True)
core=out/'libNP1160Core.a';support=out/'libNP1160Support.a'
obj=p/'aotprobe/NP1160_ios_arm64.o'
# The bootstrapper constructor must be present in the final executable.
# Force-load only this small set of two archive members; the linker can
# select the system runtime archive members according to references.
for f in (core,support):
    if f.exists():f.unlink()
subprocess.run([str(ar),'--format=darwin','rcs',str(core),str(obj),str(r/'libbootstrapperdll.o')],check=True)
libs=['libSystem.Native.a','libSystem.Globalization.Native.a','libSystem.IO.Compression.Native.a',
      'libSystem.Net.Security.Native.a','libSystem.Security.Cryptography.Native.Apple.a',
      'libRuntime.WorkstationGC.a','libeventpipe-disabled.a','libstandalonegc-disabled.a',
      'libaotminipal.a','libbrotlienc.a','libbrotlidec.a','libbrotlicommon.a']
mri='CREATE '+str(support)+'\n'+''.join('ADDLIB '+str(r/name)+'\n' for name in libs)+'SAVE\nEND\n'
subprocess.run([str(ar),'--format=darwin','-M'],input=mri,text=True,check=True)
exp=subprocess.check_output([str(nm),'--defined-only','--extern-only',str(core)],text=True)
expected={'np_ui_dev_frame','np_ui_dev_text','np_ui_dev_preview','np_controls_command','np_core_pad','np_core_keyboard','np_ui_photo_command','np_ui_tunnel_plasma','np_ui_world_marks','np_ui_world_marks_text','np_ui_cinematic_hud','np_ui_cinematic_hud_text','np_ui_pause_frame','np_ui_pause_text','np_ui_ranking_frame','np_ui_ranking_text','np_ui_failure_retry','np_ui_campaign_leave','np_ui_hud_models','np_ui_hud_radar','np_ui_hud_frame','np_ui_hud_status','np_ui_hud_text','np_ui_wheel_frame','np_ui_wheel_text','np_ui_jump_frame','np_ui_jump_text','np_ui_orbit_frame','np_solar_film_arrival_rocks','np_solar_film_arrival','np_campaign_route','np_ui_summary_frame','np_ui_summary_text','np_ui_postshop_frame','np_ui_postshop_text','np_ui_music_frame','np_ui_music_text','np_settings_command','np_ui_equipment_frame','np_ui_equipment_text','np_ui_atlas_frame','np_ui_atlas_text','np_ui_atlas_commit','np_ui_new_frame','np_ui_new_text','np_ui_new_commit','np_ui_home_frame','np_ui_home_text','np_audio_error','np_audio_route','np_audio_open','np_audio_control','np_audio_state','np_audio_pull','np_audio_volumes','np_audio_update','np_audio_film_seconds','np_audio_close','np_solar_film_open','np_solar_film_mesh','np_solar_film_data','np_solar_film_asset','np_solar_film_release_mesh','np_solar_film_frame','np_solar_film_close','np_startup_sequence_open','np_startup_sequence_frame','np_startup_sequence_handoff','np_startup_sequence_data','np_startup_sequence_close','np_core_finale_offset','np_core_take_finale_new','np_core_ui_language','np_startup_flight_open','np_startup_flight_frame','np_startup_flight_data','np_startup_flight_close','np_transition_policy','np_transition_open','np_transition_next','np_transition_data','np_transition_release_mirror','np_transition_bind','np_transition_frame','np_transition_close','np_asset_open','np_asset_close','np_campaign_create','np_campaign_read','np_campaign_command','np_core_prepare_frame',
          'np_core_boss_asset_open','np_core_boss_frame_read','np_core_boss_engine_read','np_core_fracture_asset_open','np_core_fracture_read','np_core_lance_read','np_core_gold_read','np_core_depth_sprite_read','np_orbit_traffic_read','np_orbit_rocks_read','np_planet_pose_open','np_planet_pose_read','np_planet_pose_read_clip','np_core_relay_read','np_core_relay_fx_read','np_core_robot_read','np_core_burrow_read','np_core_dust_read','np_core_vortex_read','np_core_smoke_read','np_core_searchlights_read','np_trophy_open','np_trophy_info','np_trophy_data','np_trophy_sample','np_trophy_linked','np_trophy_flight','np_trophy_sequence','np_trophy_boss_frame','np_trophy_release_meshes','np_trophy_close','np_core_portal_read','np_core_special_read','np_core_defense_read','np_core_dome_read','np_core_dome_options','np_core_relay_lights_read','np_core_relay_fx_reflected','np_planet_pose_close','np_core_create','np_core_tick','np_core_read','np_core_read_presentation','np_core_read_projectile_mesh','np_core_read_particle_mesh','np_core_read_explosion_mesh','np_core_destroy'}
actual={row.split()[-1][1:] for row in exp.splitlines() if row.split() and row.split()[-1].startswith('_np_')}
assert actual==expected,(actual,expected)
print('IOS_STATIC_ARCHIVE_PASS exports=',len(actual),'core_bytes=',core.stat().st_size,'runtime_bytes=',support.stat().st_size)
for f in (core,support): print(f.name,'members',len(subprocess.check_output([str(ar),'t',str(f)],text=True).splitlines()))
