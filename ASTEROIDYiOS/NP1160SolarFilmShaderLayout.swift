// Generated from validated original shader SPIR-V reflection.
import Foundation
enum NP1160SolarFilmShaderLayout{
 struct Field{let offset:Int;let kind:String;let stride:Int}
 struct Stage{let entry:String;let size:Int;let fields:[String:Field];let textures:[String:Int]}
 struct Pass{let vertex:Stage;let fragment:Stage;let attrs:[String:Int]}
 static let passes:[String:Pass]=[
  "background":Pass(
   vertex:Stage(entry:"np1160FilmBackgroundVertex",size:112,fields:["time":Field(offset:0,kind:"float",stride:0),"eye":Field(offset:16,kind:"vec3",stride:0),"cam":Field(offset:32,kind:"mat3",stride:16),"focal":Field(offset:80,kind:"float",stride:0),"npOrientation1160":Field(offset:96,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmBackgroundFragment",size:112,fields:["time":Field(offset:0,kind:"float",stride:0),"eye":Field(offset:16,kind:"vec3",stride:0),"cam":Field(offset:32,kind:"mat3",stride:16),"focal":Field(offset:80,kind:"float",stride:0),"npOrientation1160":Field(offset:96,kind:"vec4",stride:0)],textures:["grain":6]),
   attrs:[:]),
  "blur":Pass(
   vertex:Stage(entry:"np1160FilmBlurVertex",size:32,fields:["time":Field(offset:0,kind:"float",stride:0),"blur":Field(offset:4,kind:"float",stride:0),"npOrientation1160":Field(offset:16,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmBlurFragment",size:32,fields:["time":Field(offset:0,kind:"float",stride:0),"blur":Field(offset:4,kind:"float",stride:0),"npOrientation1160":Field(offset:16,kind:"vec4",stride:0)],textures:["env":7]),
   attrs:[:]),
  "canyon":Pass(
   vertex:Stage(entry:"np1160FilmCanyonVertex",size:96,fields:["R":Field(offset:0,kind:"mat3",stride:16),"loc":Field(offset:48,kind:"vec3",stride:0),"focal":Field(offset:60,kind:"float",stride:0),"time":Field(offset:64,kind:"float",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmCanyonFragment",size:96,fields:["R":Field(offset:0,kind:"mat3",stride:16),"loc":Field(offset:48,kind:"vec3",stride:0),"focal":Field(offset:60,kind:"float",stride:0),"time":Field(offset:64,kind:"float",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0)],textures:["grain":6,"stoneMap":9,"stoneN":10]),
   attrs:["pos":0,"nor":1,"data":2]),
  "composite":Pass(
   vertex:Stage(entry:"np1160FilmCompositeVertex",size:32,fields:["time":Field(offset:0,kind:"float",stride:0),"npOrientation1160":Field(offset:16,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmCompositeFragment",size:0,fields:[:],textures:["vapor":13,"env":7]),
   attrs:[:]),
  "engine_rocks":Pass(
   vertex:Stage(entry:"np1160FilmEngineRocksVertex",size:96,fields:["R":Field(offset:0,kind:"mat3",stride:16),"loc":Field(offset:48,kind:"vec3",stride:0),"focal":Field(offset:60,kind:"float",stride:0),"portalStrength1065":Field(offset:64,kind:"float",stride:0),"portalFront1065":Field(offset:68,kind:"float",stride:0),"time":Field(offset:72,kind:"float",stride:0),"boost":Field(offset:76,kind:"float",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmEngineRocksFragment",size:96,fields:["R":Field(offset:0,kind:"mat3",stride:16),"loc":Field(offset:48,kind:"vec3",stride:0),"focal":Field(offset:60,kind:"float",stride:0),"portalStrength1065":Field(offset:64,kind:"float",stride:0),"portalFront1065":Field(offset:68,kind:"float",stride:0),"time":Field(offset:72,kind:"float",stride:0),"boost":Field(offset:76,kind:"float",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0)],textures:["rock":1,"stoneMap":9,"stoneN":10,"lava":2]),
   attrs:["pos":0,"nor":1,"kind":2]),
  "finish":Pass(
   vertex:Stage(entry:"np1160FilmFinishVertex",size:608,fields:["portalStrength1065":Field(offset:0,kind:"float",stride:0),"portalFront1065":Field(offset:4,kind:"float",stride:0),"portalRootA1065":Field(offset:16,kind:"vec3",stride:0),"portalRootB1065":Field(offset:32,kind:"vec3",stride:0),"portalModel1065":Field(offset:48,kind:"mat3",stride:16),"portalOrigin1065":Field(offset:96,kind:"vec3",stride:0),"focal":Field(offset:108,kind:"float",stride:0),"time":Field(offset:112,kind:"float",stride:0),"A":Field(offset:128,kind:"vec3",stride:0),"B":Field(offset:144,kind:"vec3",stride:0),"engine":Field(offset:156,kind:"float",stride:0),"fade":Field(offset:160,kind:"float",stride:0),"flash":Field(offset:164,kind:"float",stride:0),"sun":Field(offset:168,kind:"vec2",stride:0),"escortCount1088":Field(offset:176,kind:"int",stride:0),"escortJet1088":Field(offset:192,kind:"vec3",stride:16),"escortPower1088":Field(offset:384,kind:"float",stride:16),"npOrientation1160":Field(offset:576,kind:"vec4",stride:0),"npViewport1160":Field(offset:592,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmFinishFragment",size:608,fields:["portalStrength1065":Field(offset:0,kind:"float",stride:0),"portalFront1065":Field(offset:4,kind:"float",stride:0),"portalRootA1065":Field(offset:16,kind:"vec3",stride:0),"portalRootB1065":Field(offset:32,kind:"vec3",stride:0),"portalModel1065":Field(offset:48,kind:"mat3",stride:16),"portalOrigin1065":Field(offset:96,kind:"vec3",stride:0),"focal":Field(offset:108,kind:"float",stride:0),"time":Field(offset:112,kind:"float",stride:0),"A":Field(offset:128,kind:"vec3",stride:0),"B":Field(offset:144,kind:"vec3",stride:0),"engine":Field(offset:156,kind:"float",stride:0),"fade":Field(offset:160,kind:"float",stride:0),"flash":Field(offset:164,kind:"float",stride:0),"sun":Field(offset:168,kind:"vec2",stride:0),"escortCount1088":Field(offset:176,kind:"int",stride:0),"escortJet1088":Field(offset:192,kind:"vec3",stride:16),"escortPower1088":Field(offset:384,kind:"float",stride:16),"npOrientation1160":Field(offset:576,kind:"vec4",stride:0),"npViewport1160":Field(offset:592,kind:"vec4",stride:0)],textures:["grain":6,"scene":8,"escortDepth1088":13]),
   attrs:[:]),
  "lens":Pass(
   vertex:Stage(entry:"np1160FilmLensVertex",size:112,fields:["f":Field(offset:0,kind:"float",stride:0),"lum":Field(offset:4,kind:"float",stride:0),"t":Field(offset:8,kind:"float",stride:0),"cam":Field(offset:16,kind:"mat3",stride:16),"sun":Field(offset:64,kind:"vec2",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0),"npViewport1160":Field(offset:96,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmLensFragment",size:112,fields:["f":Field(offset:0,kind:"float",stride:0),"lum":Field(offset:4,kind:"float",stride:0),"t":Field(offset:8,kind:"float",stride:0),"cam":Field(offset:16,kind:"mat3",stride:16),"sun":Field(offset:64,kind:"vec2",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0),"npViewport1160":Field(offset:96,kind:"vec4",stride:0)],textures:["space":3,"maskTex":2,"src":1]),
   attrs:[:]),
  "logo":Pass(
   vertex:Stage(entry:"np1160FilmLogoVertex",size:48,fields:["white":Field(offset:0,kind:"float",stride:0),"opacity":Field(offset:4,kind:"float",stride:0),"npOrientation1160":Field(offset:16,kind:"vec4",stride:0),"npViewport1160":Field(offset:32,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmLogoFragment",size:48,fields:["white":Field(offset:0,kind:"float",stride:0),"opacity":Field(offset:4,kind:"float",stride:0),"npOrientation1160":Field(offset:16,kind:"vec4",stride:0),"npViewport1160":Field(offset:32,kind:"vec4",stride:0)],textures:["logo":1]),
   attrs:[:]),
  "mask":Pass(
   vertex:Stage(entry:"np1160FilmMaskVertex",size:16,fields:["npOrientation1160":Field(offset:0,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmMaskFragment",size:0,fields:[:],textures:["depthTex":1]),
   attrs:[:]),
  "material":Pass(
   vertex:Stage(entry:"np1160FilmMaterialVertex",size:32,fields:["isHull":Field(offset:0,kind:"int",stride:0),"npOrientation1160":Field(offset:16,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmMaterialFragment",size:32,fields:["isHull":Field(offset:0,kind:"int",stride:0),"npOrientation1160":Field(offset:16,kind:"vec4",stride:0)],textures:["grain":6,"hull":3,"rough":5,"normalTex":4,"rock":1,"lava":2,"hot":7]),
   attrs:[:]),
  "portal":Pass(
   vertex:Stage(entry:"np1160FilmPortalVertex",size:96,fields:["R":Field(offset:0,kind:"mat3",stride:16),"loc":Field(offset:48,kind:"vec3",stride:0),"focal":Field(offset:60,kind:"float",stride:0),"time":Field(offset:64,kind:"float",stride:0),"power":Field(offset:68,kind:"float",stride:0),"surface":Field(offset:72,kind:"float",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmPortalFragment",size:96,fields:["R":Field(offset:0,kind:"mat3",stride:16),"loc":Field(offset:48,kind:"vec3",stride:0),"focal":Field(offset:60,kind:"float",stride:0),"time":Field(offset:64,kind:"float",stride:0),"power":Field(offset:68,kind:"float",stride:0),"surface":Field(offset:72,kind:"float",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0)],textures:["grain":6,"clr":13,"nm":15]),
   attrs:["pos":0,"nor":1,"st":2]),
  "ship_planet":Pass(
   vertex:Stage(entry:"np1160FilmShipPlanetVertex",size:176,fields:["R":Field(offset:0,kind:"mat3",stride:16),"loc":Field(offset:48,kind:"vec3",stride:0),"focal":Field(offset:60,kind:"float",stride:0),"portalStrength1065":Field(offset:64,kind:"float",stride:0),"portalFront1065":Field(offset:68,kind:"float",stride:0),"portalRootA1065":Field(offset:80,kind:"vec3",stride:0),"portalRootB1065":Field(offset:96,kind:"vec3",stride:0),"ship":Field(offset:108,kind:"int",stride:0),"time":Field(offset:112,kind:"float",stride:0),"boost":Field(offset:116,kind:"float",stride:0),"power":Field(offset:120,kind:"float",stride:0),"e1":Field(offset:128,kind:"vec3",stride:0),"e2":Field(offset:144,kind:"vec3",stride:0),"npOrientation1160":Field(offset:160,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmShipPlanetFragment",size:176,fields:["R":Field(offset:0,kind:"mat3",stride:16),"loc":Field(offset:48,kind:"vec3",stride:0),"focal":Field(offset:60,kind:"float",stride:0),"portalStrength1065":Field(offset:64,kind:"float",stride:0),"portalFront1065":Field(offset:68,kind:"float",stride:0),"portalRootA1065":Field(offset:80,kind:"vec3",stride:0),"portalRootB1065":Field(offset:96,kind:"vec3",stride:0),"ship":Field(offset:108,kind:"int",stride:0),"time":Field(offset:112,kind:"float",stride:0),"boost":Field(offset:116,kind:"float",stride:0),"power":Field(offset:120,kind:"float",stride:0),"e1":Field(offset:128,kind:"vec3",stride:0),"e2":Field(offset:144,kind:"vec3",stride:0),"npOrientation1160":Field(offset:160,kind:"vec4",stride:0)],textures:["paintMap":11,"paintN":12,"stoneMap":9,"stoneN":10,"lava":2,"rock":1]),
   attrs:["pos":0,"nor":1,"st":3,"occ":4,"colour":2]),
  "smoke":Pass(
   vertex:Stage(entry:"np1160FilmSmokeVertex",size:96,fields:["time":Field(offset:0,kind:"float",stride:0),"cam":Field(offset:16,kind:"mat3",stride:16),"eye":Field(offset:64,kind:"vec3",stride:0),"focal":Field(offset:76,kind:"float",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmSmokeFragment",size:96,fields:["time":Field(offset:0,kind:"float",stride:0),"cam":Field(offset:16,kind:"mat3",stride:16),"eye":Field(offset:64,kind:"vec3",stride:0),"focal":Field(offset:76,kind:"float",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0)],textures:["ash":13,"depth":14,"grain":6]),
   attrs:[:]),
  "warp_jump":Pass(
   vertex:Stage(entry:"np1160FilmWarpJumpVertex",size:48,fields:["time":Field(offset:0,kind:"float",stride:0),"center":Field(offset:8,kind:"vec2",stride:0),"velocity":Field(offset:16,kind:"float",stride:0),"surge":Field(offset:20,kind:"float",stride:0),"npOrientation1160":Field(offset:32,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmWarpJumpFragment",size:48,fields:["time":Field(offset:0,kind:"float",stride:0),"center":Field(offset:8,kind:"vec2",stride:0),"velocity":Field(offset:16,kind:"float",stride:0),"surge":Field(offset:20,kind:"float",stride:0),"npOrientation1160":Field(offset:32,kind:"vec4",stride:0)],textures:["env":7]),
   attrs:[:]),
  "warp_trails":Pass(
   vertex:Stage(entry:"np1160FilmWarpTrailsVertex",size:96,fields:["cam":Field(offset:0,kind:"mat3",stride:16),"eye":Field(offset:48,kind:"vec3",stride:0),"focal":Field(offset:60,kind:"float",stride:0),"vel":Field(offset:64,kind:"float",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmWarpTrailsFragment",size:0,fields:[:],textures:[:]),
   attrs:["pos":0,"side":1,"temp":2]),
  "warp_tunnel":Pass(
   vertex:Stage(entry:"np1160FilmWarpTunnelVertex",size:96,fields:["cam":Field(offset:0,kind:"mat3",stride:16),"eye":Field(offset:48,kind:"vec3",stride:0),"focal":Field(offset:60,kind:"float",stride:0),"time":Field(offset:64,kind:"float",stride:0),"surge":Field(offset:68,kind:"float",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0)],textures:[:]),
   fragment:Stage(entry:"np1160FilmWarpTunnelFragment",size:96,fields:["cam":Field(offset:0,kind:"mat3",stride:16),"eye":Field(offset:48,kind:"vec3",stride:0),"focal":Field(offset:60,kind:"float",stride:0),"time":Field(offset:64,kind:"float",stride:0),"surge":Field(offset:68,kind:"float",stride:0),"npOrientation1160":Field(offset:80,kind:"vec4",stride:0)],textures:["cloud":13]),
   attrs:["pos":0,"ring":1]),
 ]
}
