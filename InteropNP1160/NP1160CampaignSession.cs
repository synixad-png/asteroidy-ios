using System;
using System.Runtime.InteropServices;
using Asteroidy;
namespace Nebulance.IOS {
 // All state transitions, economy, weapon eligibility and storage remain the
 // original PC Game methods. The mobile UI never invents unlocked missions.
 public enum CampaignAction {
  StartFresh=1,ContinueSaved,LaunchMission,ConfirmOrbit,CycleOrbit,SkipCinematic,
  Pause,Resume,Buy,ContinueShop,NextMission,Equip,UseBomb,Save,ReturnMenu,CycleWeapon,ToggleTrophyView,FinaleAction,SelectOrbit
 }
 [StructLayout(LayoutKind.Sequential, Pack=4)]
 public struct CampaignState {
  public int Mode,Level,ShipType,Difficulty,CompletedMask,UnlockedMask,ShipTokens,
   Weapon,WeaponLevel,RapidLevel,OwnedMask,Ammo,Bombs,BoostCharges,
   WheelOpen,WheelSelection,BossArrival,SummaryActive,SceneBusy,OrbitTarget,OrbitEntry;
  public float WheelFocus,WheelTimeScale,SceneBlack,IntroTime,SummaryTime,ShieldEnergy;
 }
 public sealed partial class CoreSession {
  bool wheelHeld1160;
  bool campaignConfigured1160;bool finaleNewRequested1160;
  public float FinaleEscortOffset(){if(!game.Finale969||!game.CoopEnabled62||game.CoopEliminated2_62)return 0;return (float)(2.4/(game.TransitionHullScale909>0?game.TransitionHullScale909:.53*Game.ObjectScale));}
  public bool TakeFinaleNew(){bool value=finaleNewRequested1160;finaleNewRequested1160=false;return value;}
  public int UILanguage(int value){if(value>=0&&value<4)Localization1104.Select(value);return Localization1104.Current;}
  public void ConfigureCampaign(int ship,int difficulty){
   if(ship<0||ship>2||difficulty<0||difficulty>2)throw new ArgumentOutOfRangeException();
   if(game.Mode!=Mode.Menu)throw new InvalidOperationException("campaign configuration outside menu");
   game.ShipType=ship;game.Difficulty=difficulty;game.SphereCombat67=true;
   game.PlanetHub50=true;game.SceneTransitions=true;campaignConfigured1160=true;InstallTransitionGate1160();
  }
  public bool CampaignCommand(CampaignAction command,int argument){
   if(command==CampaignAction.ToggleTrophyView){if(!game.TrophyActive891||game.Mode==Mode.Paused)return false;game.ToggleTrophyView894();return true;}
   if(command==CampaignAction.SkipCinematic&&game.TrophyActive891&&game.Mode!=Mode.Paused){game.SkipTrophy891();return true;}
   if(!campaignConfigured1160)return false;
   string message;
   switch(command){
    case CampaignAction.StartFresh:
     if(game.Mode!=Mode.Menu||game.SceneBusy)return false;
     game.FreshRequested61=true;game.StartCampaignFromMenu857();return true;
    case CampaignAction.ContinueSaved:return game.ContinueActive358(out message);
    case CampaignAction.LaunchMission:return game.LaunchCampaignMission(argument);
    case CampaignAction.ConfirmOrbit:return game.ConfirmOrbitAction();
    case CampaignAction.SelectOrbit:
     if(game.Mode!=Mode.Orbit||game.SceneBusy||argument<1||argument>Game.AtlasMissionCount276||!game.MissionUnlocked50(argument))return false;
     var tile=OrbitHud330.Tile(argument);game.OrbitClick51(tile.X+tile.Width*.5f,tile.Y+tile.Height*.5f);return game.OrbitTarget50==argument;
    case CampaignAction.CycleOrbit:if(game.Mode!=Mode.Orbit)return false;game.CycleOrbitTarget51();return true;
    case CampaignAction.SkipCinematic:
     if(game.BossArrivalActive86){game.SkipBossArrival86();return true;}
     if(game.Mode==Mode.Intro&&game.IntroTime>.6f){game.FinishIntro();return true;}
     return false;
    case CampaignAction.Pause:if(game.Mode==Mode.Paused||game.SceneBusy)return false;game.Pause();return game.Mode==Mode.Paused;
    case CampaignAction.Resume:if(game.Mode!=Mode.Paused)return false;game.Resume();return true;
    case CampaignAction.Buy:return game.Buy(argument);
    case CampaignAction.ContinueShop:if(game.Mode!=Mode.Shop||game.SceneBusy)return false;game.Continue();return true;
    case CampaignAction.NextMission:if(!game.CanNextHubMission261||game.SceneBusy)return false;game.NextHubMission261();return true;
    case CampaignAction.Equip:if(argument<0||argument>=5)return false;game.Equip((Weapon)argument);return (int)game.Weapon==argument;
    case CampaignAction.UseBomb:return game.UseBomb();
    case CampaignAction.Save:return game.SaveSlot61(0,out message);
    case CampaignAction.ReturnMenu:game.ReturnToMenu();return true;
    case CampaignAction.FinaleAction:
     if(!game.Finale969||game.SceneBusy||argument<0||argument>1)return false;
     game.EndPresentation(delegate{game.ReturnToMenu();if(argument==0&&game.Mode==Mode.Menu)finaleNewRequested1160=true;});return true;
    case CampaignAction.CycleWeapon:if(!game.IsActive)return false;game.CycleWeapon();return true;
    default:return false;
   }
  }
  // Host routing describes the existing Game mode; never duplicates campaign state.
  public int[] CampaignRoute1160(){
   if(devTunnelPending1160&&game.Mode!=Mode.Shop)devTunnelPending1160=false;Mode scene=devTunnelPending1160?Mode.Tunnel:game.Mode==Mode.Paused?game.PausedFrom:game.Mode;
   return new[]{(int)game.Mode,(int)scene,game.Level,game.ShipType,game.SceneBusy?1:0,game.SceneRevision,game.UiRevision,
    game.Finale969?1:0,game.IntroVisible?1:0,game.TrophyActive891?1:0,game.CoopEnabled62?1:0,game.OrbitTarget50,
    scene==Mode.Orbit?game.OrbitEntryMission56:0,game.SummaryActive166?1:0,game.BossArrivalActive86?1:0,game.SectorSecured?1:0};
  }
  public void ReadCampaign(out CampaignState state) {
   int unlocked=0,owned=0;
   for(int i=1;i<=25;i++)if(game.MissionUnlocked50(i))unlocked|=1<<(i-1);
   for(int i=0;i<5;i++)if(game.WheelOwned1112(i))owned|=1<<i;
   state=new CampaignState{Mode=(int)game.Mode,Level=game.Level,ShipType=game.ShipType,Difficulty=game.Difficulty,
    CompletedMask=game.CompletedMissions50,UnlockedMask=unlocked,ShipTokens=game.Tokens,
    Weapon=(int)game.Weapon,WeaponLevel=game.UpgradeLevel,RapidLevel=game.RapidLevel,OwnedMask=owned,
    Ammo=game.IonAmmo,Bombs=game.Bombs,BoostCharges=game.BoostCharges71,
    WheelOpen=game.WheelOpen1112?1:0,WheelSelection=game.WheelSelection1112,WheelFocus=game.WheelFocus1112,WheelTimeScale=game.WheelTimeScale1112,
    BossArrival=game.BossArrivalActive86?1:0,SummaryActive=game.SummaryActive166?1:0,SceneBusy=game.SceneBusy?1:0,
    OrbitTarget=game.OrbitTarget50,OrbitEntry=game.Mode==Mode.Orbit?game.OrbitEntryMission56:0,SceneBlack=game.SceneBlack,
    IntroTime=game.IntroTime,SummaryTime=game.SummaryTime166,ShieldEnergy=game.TarczaEnergy145};
  }
  // This is the PC host's actual frame-level wheel handling. Input bit 16
  // is held R2/button, bit 64 is right-stick auto-fire, bit 1 manual fire.
  // Auto-fire guard cannot suppress movement, aim, manual fire or rockets.
  public float PrepareFrame(float wallSeconds,bool uiBlocked,ref FrameInput primary) {
   if(float.IsNaN(wallSeconds)||float.IsInfinity(wallSeconds)||wallSeconds<0)throw new ArgumentOutOfRangeException();
   bool wheelHeld=(primary.Flags&16)!=0;
   game.HandleWheelPad1112(wheelHeld,wheelHeld&&!wheelHeld1160,!uiBlocked,
     (primary.Flags&65536)!=0?nativePadAimX1160:primary.AimX,(primary.Flags&65536)!=0?nativePadAimY1160:primary.AimY,
     (primary.Flags&65536)!=0?Math.Max(.27f,nativeControls1160.DeadZone*.01f):(primary.Flags&FrameInput.RawPad1160)!=0?Math.Max(.27f,FactoryPreferences860.DeadZone*.01f):.27f);
   primary.NormalizePad1160(game.Mode==Mode.Tunnel,game.Mode==Mode.Orbit);
   wheelHeld1160=wheelHeld;
   bool auto=ControlSettings.PadAutoFireHeld1160(primary.AimX,primary.AimY);
   game.TickWheel1112(Math.Min(wallSeconds,.1f),uiBlocked,game.WheelPadAutoFireGuard1160&&auto);
   if(uiBlocked||game.WheelInputBlocked1112)primary=new FrameInput();
   else if((primary.Flags&64)!=0&&auto&&!game.WheelPadAutoFireGuard1160)primary.Flags|=1;
   return game.WheelTimeScale1112;
  }
 }
}
