import Foundation
/// Exact NP1042 periodic advection. The clock comes from the current common
/// render interpolation; 20 seconds of zero presence skip both draw passes.
enum NP1160GasTiming {
    static func phase(_ time:Float)->Float{max(0,time).truncatingRemainder(dividingBy:48)}
    static func shaderClock(_ time:Float,motion:Bool,warm:Bool)->Float{warm ? 9:motion ? time:0}
    static func shaderTravel(_ time:Float,motion:Bool,warm:Bool)->Float{warm ? -11:motion ? phase(time)-20:0}
    static func presence(_ time:Float)->Float{
        let p=phase(time),x=max(0,min(1,min((p-8)/8,(36-p)/8)))
        return x*x*(3-2*x)
    }
}
