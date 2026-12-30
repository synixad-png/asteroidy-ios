#ifndef NP1160_CORE_ABI_H
#define NP1160_CORE_ABI_H
#include <stdint.h>
/* Diagnostic bridge ABI, not a released iOS API. Fixed-width fields, no bools,
   strings, managed pointers, implicit structs or platform-dependent integers. */
typedef struct {
    float move_x, move_y, aim_x, aim_y;
    int32_t flags;
} NPFrameInput;
typedef struct {
    int32_t level, mode, score, tokens, lives, weapon, shots, hits, rocks, bugs,
            bullets, boss_projectiles, enemy_shots, boss_health, boss_active, pickups;
    float time, ship_x, ship_y, vel_x, vel_y, heading;
} NPFrameState;
typedef struct { int32_t kind; float x,y; } NPEntityState;
typedef void (*NPTickFn)(NPFrameInput*, NPFrameInput*);
typedef void (*NPReadFn)(NPFrameState*);
typedef struct {
    float clock,ship_x,ship_y,ship_heading,ship_bank,ship_pitch,ship_power;
    float focus_x,focus_y,focus_z,right_x,right_y,right_z,up_x,up_y,up_z;
    int32_t level,mode,actor_count,ship_type,hull,armor,max_hull,max_armor,shield_active,coop_active,summary_active,boss_arrival_active;
    float shield_energy,shield_max,shield_flash,invincible,summary_time,boss_arrival_progress,boss_arrival_scale,eye_radius;
    float sun_x,sun_y,sun_z;
    float view0,view1,view2,view3,view4,view5,view6,view7,view8,view9,view10,view11,view12,view13,view14,view15;
    int32_t camera_flags;
    float pilot0,pilot1,pilot2,pilot3,pilot4,pilot5,pilot6,pilot7,pilot8,pilot9,pilot10,pilot11,pilot12,pilot13,pilot14,pilot15;
    int32_t pilot_visible;float pilot_flame_power;
    int32_t planet_surface,planet_asset_level;float world_scale,shell_radius;
    float pilot_two0,pilot_two1,pilot_two2,pilot_two3,pilot_two4,pilot_two5,pilot_two6,pilot_two7,pilot_two8,pilot_two9,pilot_two10,pilot_two11,pilot_two12,pilot_two13,pilot_two14,pilot_two15;
    int32_t pilot_two_visible,pilot_two_shadow;float pilot_two_flame_power;
} NPRenderFrame;
typedef struct {
    int32_t kind,source_kind,flags,shape_seed,armor_tier,health,max_health,original_health,owner,value,damage,pierce,burst;
    float x,y,angle,bank,pitch,height,life,vx,vy,radius,mass,spin,age,scale,max_life,gun_aim,muzzle,telegraph,fire_clock,phase,carrier_departure,carrier_x,carrier_y,carrier_z;
    int32_t matrix_kind,asset_variant;
    float m0,m1,m2,m3,m4,m5,m6,m7,m8,m9,m10,m11,m12,m13,m14,m15;
} NPRenderActor;
typedef struct {
    int32_t mode,level,ship_type,difficulty,completed_mask,unlocked_mask,ship_tokens,
        weapon,weapon_level,rapid_level,owned_mask,ammo,bombs,boost_charges,
        wheel_open,wheel_selection,boss_arrival,summary_active,scene_busy,orbit_target,orbit_entry;
    float wheel_focus,wheel_time_scale,scene_black,intro_time,summary_time,shield_energy;
} NPCampaignState;
void* np_campaign_create(int32_t seed,int32_t ship,int32_t difficulty);
int32_t np_campaign_command(void*,int32_t action,int32_t value);
int32_t np_ui_orbit_frame(void*,float* dest,int32_t capacity);
int32_t np_campaign_route(void*,int32_t* dest,int32_t capacity);
int32_t np_campaign_read(void*,NPCampaignState*);
int32_t np_controls_command(void*,int32_t op,int32_t action,int32_t value);
int32_t np_core_pad(void*,int32_t player,int32_t buttons,const float* axes,NPFrameInput* out);
int32_t np_core_keyboard(void*,const int32_t* keys,int32_t count,NPFrameInput* out);
int32_t np_core_prepare_frame(void*,float wall_seconds,int32_t ui_blocked,NPFrameInput*,float* time_scale);
void* np_core_create(int32_t seed,int32_t level,int32_t difficulty);
int32_t np_core_tick(void*,NPFrameInput*,NPFrameInput*);
int32_t np_core_read(void*,NPFrameState*);
int32_t np_core_read_presentation(void*,float,NPRenderFrame*,NPRenderActor*,int32_t);
int32_t np_core_read_explosion_mesh(void*,float phase,float* floats,int32_t capacity);
int32_t np_core_read_particle_mesh(void*,float phase,int32_t stride,float* floats,int32_t capacity);
int32_t np_core_read_projectile_mesh(void*,float phase,float* floats,int32_t capacity);
typedef struct {
    float m0,m1,m2,m3,m4,m5,m6,m7,m8,m9,m10,m11,m12,m13,m14,m15;
    float w0,w1,w2,w3,w4,w5;
    int32_t weight_count,active;
} NPPlanetNodePose;
/* B82 asset lease uses np_asset_close; vertex stream has 12 floats/vertex.
   Frame stream: 16-float header, 44-float source part rows. */
void* np_core_boss_asset_open(void*,int32_t which,const void** bytes,int32_t* length);
void* np_core_fracture_asset_open(void*,int32_t kind,int32_t which,const void** data,int32_t* length);
int32_t np_core_depth_sprite_read(void*,float phase,float* floats,int32_t capacity);
int32_t np_core_gold_read(void*,float phase,float* floats,int32_t capacity);
int32_t np_core_lance_read(void*,float phase,float* floats,int32_t capacity);
int32_t np_core_relay_fx_reflected(void*,float phase,float eye_x,float eye_y,float eye_z,const float planes[24],float*,int32_t capacity);
int32_t np_core_dome_options(void*,const int32_t*,int32_t count);
int32_t np_core_dome_read(void*,float phase,float*,int32_t capacity);
float np_core_finale_offset(void *core);
int32_t np_core_take_finale_new(void *core);
int32_t np_core_ui_language(void *core,int32_t value); /* -1 reads; 0 EN,1 PL,2 DE,3 RU */
/* Exact source authored SolarFlare film (one mesh at a time; near reuses caldera vertices). */
int32_t np_ui_music_frame(void*,double seconds,int32_t action,int32_t key,float x,float y,int32_t reduced,float* dest,int32_t capacity);
void* np_ui_music_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_settings_command(void*,int32_t op,int32_t id,int32_t value);
int32_t np_ui_hud_frame(void*,double seconds,float* dest,int32_t capacity);
int32_t np_ui_hud_models(void*,float* dest,int32_t capacity);
int32_t np_ui_hud_radar(void*,float* dest,int32_t capacity);
int32_t np_ui_hud_status(void*,float* dest,int32_t capacity);
void* np_ui_hud_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_ui_wheel_frame(void*,float* dest,int32_t capacity);
void* np_ui_wheel_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_ui_jump_frame(void*,float* dest,int32_t capacity);
void* np_ui_jump_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_ui_summary_frame(void*,float* dest,int32_t capacity);
void* np_ui_summary_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_ui_postshop_frame(void*,double seconds,int32_t action,int32_t key,float x,float y,int32_t reduced,float* dest,int32_t capacity);
void* np_ui_postshop_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_ui_equipment_frame(void*,double seconds,int32_t page,int32_t action,int32_t key,float x,float y,int32_t reduced,float* dest,int32_t capacity);
void* np_ui_equipment_text(void*,int32_t page,int32_t index,const void** data,int32_t* length);
int32_t np_ui_atlas_frame(void*,double seconds,int32_t action,int32_t key,float x,float y,int32_t reduced,float* dest,int32_t capacity);
void* np_ui_atlas_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_ui_atlas_commit(void*);
int32_t np_ui_new_frame(void*,double seconds,int32_t action,int32_t key,float x,float y,int32_t reduced,float* dest,int32_t capacity);
void* np_ui_new_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_ui_new_commit(void*);
int32_t np_ui_photo_command(void*,int32_t op,double now,float strafe,float travel,float lift,float yaw,float pitch,int32_t fast);
int32_t np_ui_tunnel_plasma(void*,float phase,double aspect,float* dest,int32_t capacity);
int32_t np_ui_world_marks(void*,float phase,float* dest,int32_t capacity);
void* np_ui_world_marks_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_ui_cinematic_hud(void*,float phase,double aspect,float* dest,int32_t capacity);
void* np_ui_cinematic_hud_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_ui_pause_frame(void*,double seconds,int32_t action,int32_t dx,int32_t dy,float x,float y,int32_t reduced,float* dest,int32_t capacity);
void* np_ui_pause_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_ui_ranking_frame(void*,double seconds,int32_t action,int32_t dx,int32_t dy,float x,float y,int32_t reduced,float* dest,int32_t capacity);
void* np_ui_ranking_text(void*,int32_t index,const void** data,int32_t* length);
int32_t np_ui_failure_retry(void*);
int32_t np_ui_campaign_leave(void*);
int32_t np_ui_dev_frame(void*,double seconds,int32_t action,int32_t key,float x,float y,int32_t advance,float* dest,int32_t capacity);
void* np_ui_dev_text(void*,int32_t index,const void** data,int32_t* length);
void* np_ui_dev_preview(void*);
int32_t np_ui_home_frame(void*,double seconds,int32_t action,float x,float y,int32_t reduced,float* dest,int32_t capacity);
void* np_ui_home_text(void*,int32_t index,const void** data,int32_t* length);
void* np_audio_open(float music,float effects);
int32_t np_audio_control(void*,int32_t action);
int32_t np_audio_state(void*,int32_t* dest,int32_t capacity);
int32_t np_audio_error(void*,uint8_t* dest,int32_t capacity);
int32_t np_audio_pull(void*,int16_t* output,int32_t frames);
int32_t np_audio_volumes(void*,float music,float effects);
int32_t np_audio_route(void*,void* core);
int32_t np_audio_update(void*,void* core,int32_t presented,int32_t preview,int32_t revision);
double np_audio_film_seconds(void*);
void np_audio_close(void*);
void* np_solar_film_open(void);
int32_t np_solar_film_mesh(void*,int32_t id,int32_t *info,int32_t capacity);
void* np_solar_film_data(void*,int32_t attr,const void **bytes,int32_t *length);
void* np_solar_film_asset(void*,int32_t asset,const void **bytes,int32_t *length);
void np_solar_film_release_mesh(void*);
int32_t np_solar_film_arrival(void*,float time,int32_t mission,int32_t craft,float* target,int32_t capacity);
int32_t np_solar_film_arrival_rocks(void*,float* target,int32_t capacity);
int32_t np_solar_film_frame(void*,double seconds,int32_t width,int32_t height,int32_t handoff,float *target,int32_t capacity);
void np_solar_film_close(void*);
/* Exact source startup sequence, 88 double packet and star/noise resource leases. */
void* np_startup_sequence_open(int32_t legacy);
int32_t np_startup_sequence_handoff(void*,double dt,double seconds,double aspect,double *target,int32_t capacity);
int32_t np_startup_sequence_frame(void*,double dt,int32_t effects,int32_t work,int32_t audio,int32_t visual,int32_t film,int32_t actions,double x,double y,double scroll,int32_t width,int32_t height,double *target,int32_t capacity);
void* np_startup_sequence_data(void*,int32_t attr,const void **bytes,int32_t *length);
void np_startup_sequence_close(void*);
/* Pure original startup/finale flight. Seed xyz and elapsed time; 44 double frame. */
void* np_startup_flight_open(int32_t finale,const double seed[4]);
int32_t np_startup_flight_frame(void *flight,double dt,double yaw,double pitch,double mix,double zoom,int32_t solar,double aspect,double *target,int32_t capacity);
void* np_startup_flight_data(void *flight,int32_t attr,const void **bytes,int32_t *length);
void np_startup_flight_close(void *flight);
/* Level, craft, source generation, active/preload/keep/eligible/finale bitmask. */
int32_t np_transition_policy(void *core,int32_t *values,int32_t capacity);
void* np_transition_open(int32_t style);
int32_t np_transition_next(void *handle,int32_t *info,int32_t capacity);
/* Attributes 7: final mapped 18 doubles if visible; 8: original full star stream; 9: original 64^3 RGBA noise (AETHER only). */
void* np_transition_data(void *handle,int32_t attr,const void **bytes,int32_t *length);
void np_transition_release_mirror(void *handle);
int32_t np_transition_bind(void *handle,void *core);
int32_t np_transition_frame(void *handle,void *core,float phase,float *target,int32_t capacity);
void np_transition_close(void *handle);
void* np_trophy_open(int32_t style);
int32_t np_trophy_info(void *handle,int32_t *target,int32_t capacity);
void* np_trophy_data(void *handle,int32_t part,int32_t attr,const void **bytes,int32_t *length);
int32_t np_trophy_sample(void *handle,float time,float *target,int32_t capacity);
int32_t np_trophy_linked(void *handle,const float *portal,const float *camera,float *target,int32_t capacity);
int32_t np_trophy_flight(void *handle,void *core,const float *portal,const float *previous,const float *camera,float aspect,float planet_scale,float ship_scale,float *target,int32_t capacity);
/* 64-float header plus source fallback point/triangle rows, 7 floats each. */
int32_t np_trophy_sequence(void *handle,void *core,int32_t approach_started,float *target,int32_t capacity);
/* 20-float root and fit plus actual source B82/Astral/SDF frame. */
int32_t np_trophy_boss_frame(void *handle,void *core,float *target,int32_t capacity);
void np_trophy_release_meshes(void *handle);
void np_trophy_close(void *handle);
int32_t np_core_portal_read(void *handle,float phase,float *target,int32_t capacity);
int32_t np_core_special_read(void *handle,float phase,float *target,int32_t capacity);
int32_t np_core_defense_read(void*,float phase,float*,int32_t capacity);
int32_t np_core_searchlights_read(void*,float phase,float*,int32_t capacity);
int32_t np_core_smoke_read(void*,float*,int32_t capacity);
int32_t np_core_vortex_read(void*,float phase,float*,int32_t capacity);
int32_t np_core_dust_read(void*,float phase,float*,int32_t capacity);
int32_t np_core_burrow_read(void*,float phase,float*,int32_t capacity);
int32_t np_core_robot_read(void*,float phase,float*,int32_t capacity);
int32_t np_core_relay_fx_read(void*,float phase,float eye_x,float eye_y,float eye_z,float*,int32_t capacity);
int32_t np_core_relay_lights_read(void*,float phase,float*,int32_t capacity);
int32_t np_core_relay_read(void*,float phase,float*,int32_t capacity);
int32_t np_core_fracture_read(void*,float phase,float* floats,int32_t capacity);
int32_t np_core_boss_engine_read(void*,float phase,float* floats,int32_t capacity);
int32_t np_core_boss_frame_read(void*,float phase,float* floats,int32_t capacity);
int32_t np_orbit_traffic_read(float seconds,int32_t mission,float surface,float cargo_bound,float* values,int32_t capacity);
int32_t np_orbit_rocks_read(float seconds,float scale,float* matrices,int32_t* variants,int32_t capacity);
void* np_planet_pose_open(int32_t asset,int32_t* node_count,float bounds[4]);
int32_t np_planet_pose_read(void*,float seconds,int32_t animated,NPPlanetNodePose*,int32_t capacity);
int32_t np_planet_pose_read_clip(void*,float seconds,int32_t clip,NPPlanetNodePose*,int32_t capacity);
void np_planet_pose_close(void*);
void np_core_destroy(void*);
/* Asset IDs use read-only native leases. Caller owns the lease and closes it
   after synchronous consumption; bytes are invalid following close. */
enum NPAssetId { NP_HOME_BASE=1,NP_HOME_HEAT=2,NP_HOME_VERTICES=3,NP_HOME_TERRAIN=4,NP_HOME_GRAIN=5,NP_HOME_HEIGHT=6,
    NP_BOREAS=7,NP_MIRROR=8,NP_ECLIPSE=9,NP_MORPH=10,NP_AETHER_TERRAIN=11,NP_AETHER_CRYSTALS=12,NP_AETHER_ARCS=13,
    NP_KESTREL_MESH=14,NP_KESTREL_BASE=15,NP_VANGUARD_MESH=16,NP_VANGUARD_BASE=17,NP_BASTION_MESH=18,NP_BASTION_BASE=19,
    NP_PATROL_MESH=20,NP_PATROL_BASE=21,NP_INTERCEPTOR_MESH=22,NP_INTERCEPTOR_BASE=23,NP_KESTREL_PBR=24,NP_BASTION_PBR=25,
    NP_STATION=26,NP_BURROW_SERPENT=27,
    NP_NEW_HOME_ROCKS=28,NP_FERROFLUID_ROCKS=29,NP_MIRROR_ROCK_GEOMETRY=30,NP_ECLIPSE_ROCKS=31,NP_TRIANGLE_ROCK_GEOMETRY=32,
    NP_ITEM_SHIELD=33,NP_ITEM_BOOST=34,NP_ITEM_ENERGY=35,NP_ITEM_BOMB=36,NP_ITEM_COINS=37,
    NP_VANGUARD_NORMAL=38,NP_VANGUARD_ROUGH=39,NP_FILM_ROCK=40,NP_FILM_LAVA=41,NP_FILM_PANORAMA=42,NP_MISSION_STARS=43,NP_MIRROR_PANELS=44,NP_TRIANGLE_CONTOURS=45,NP_TRIANGLE_WIRE=46,NP_AMIGA_TERRAIN=47,NP_AMIGA_ROCK=48,NP_LEGACY_ROCKS=49,NP_CARGO=50,NP_CARRIER=51,NP_CARGO_ENVIRONMENT=52,NP_CARGO_BRDF=53,NP_CARGO_SOCKETS=54,NP_ASTRAL_BOSS=55,NP_LANCE_MESH=56,NP_RADIAL_SPRITE=57 };
void* np_asset_open(int32_t id, const void** bytes, int32_t* length);
void np_asset_close(void* lease);
#endif

