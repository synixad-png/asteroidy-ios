#if NP1160_HUD_LABEL_POLICY_TEST
import Foundation
@main struct HUDLabelPolicyTest{
    static func main()throws{
        let gates=[13,18,21,23,25,26,27,28,29,33]
        var tested=0,totalReads=0
        for word in 0..<(1<<gates.count){
            var rows=[Float](repeating:0,count:392);rows[0]=1
            for (i,g) in gates.enumerated(){rows[g]=(word&(1<<i)) != 0 ? 1:0}
            let full=(0..<33).map{"native-\($0)"}
            // Independently enumerate the original Canvas draw branches.
            var expected=Set(0..<20)
            if rows[26]>0{expected.insert(20)}
            if rows[13]>0{expected.insert(21)}
            else if rows[27]>0{expected.insert(22)}
            else if rows[28]>0{expected.insert(23)}
            if rows[25]>0{expected.formUnion([24,25])}
            if rows[23]>0{expected.insert(26)}
            if rows[18]>0{expected.formUnion([27,28,29]);if rows[21]>0{expected.insert(30)}}
            if rows[29]>0{expected.insert(31)}
            if rows[33]>0{expected.insert(32)}
            var called=[Int]()
            let result=try NP1160HUDLabelPolicy.labels(rows){i in called.append(Int(i));return full[Int(i)]}
            precondition(result.count==33 && Set(called)==expected && called==called.sorted())
            for i in 0..<33{precondition(result[i]==(expected.contains(i) ? full[i]:""))}
            totalReads+=called.count;tested+=1
        }
        var hidden=[Float](repeating:0,count:392);hidden[13]=1
        let absent=try NP1160HUDLabelPolicy.labels(hidden){_ in fatalError("hidden HUD text queried")}
        precondition(absent.isEmpty)
        print("NP1160 HUD LABEL POLICY PASS variants=\(tested) full_reads=\(tested*33) candidate_reads=\(totalReads)")
    }
}
#endif
