import XCTest
@testable import GraceLanguage
import SwiftletUtilities

final class GraceLanguageTests: XCTestCase {
    func testGrace() throws {
        let code = """
        import StandardLib;
        
        main {
            var n:integer = 5;
            var x:int = 5;
        
            return ($n + $x);
        }
        """
        
        let result = try GraceRuntime.shared.run(program: code)
        
        XCTAssert(result?.int == 10)
    }
    
    func testArrayAssign() throws {
        let code = """
        import StandardLib;
        
        main {
            var a1:int array = [];
            var a2:int array = [1,2,3,4,5];
        
            let $a1 = $a2;
        
            return @count($a1);
        }
        """
        
        let result = try GraceRuntime.shared.run(program: code)
        
        XCTAssert(result?.int == 5)
    }
    
    func testMacro() throws {
        let result = try GraceRuntime.shared.expandMacros(in: "The answer is: @intMath(40,'+',2)")
        XCTAssert(result == "The answer is: 42")
    }
    
    func testNegativeInt() throws {
        let code = """
        import StandardLib;
        
        main {
            var n:int = 5;
        
            return @negateInt($n);
        }
        """
        
        let result = try GraceRuntime.shared.run(program: code)
        
        XCTAssert(result?.int == -5)
    }
    
    func testTrueNegative() throws {
        let code = """
        import StandardLib;
        
        main {
            var n:int = -5;
        
            return $n;
        }
        """
        
        let result = try GraceRuntime.shared.run(program: code)
        
        XCTAssert(result?.int == -5)
    }
    
    func testNegativeFloat() throws {
        let code = """
        import StandardLib;
        
        main {
            var n:float = 5.0;
        
            return @negateFloat($n);
        }
        """
        
        let result = try GraceRuntime.shared.run(program: code)
        
        XCTAssert(result?.float == -5.0)
    }
    
    func testNegativeCheat() throws {
        let code = """
        import StandardLib;
        
        main {
            var n:int = 5;
        
            return ($n + '-1');
        }
        """
        
        let result = try GraceRuntime.shared.run(program: code)
        
        XCTAssert(result?.float == 4)
    }
    
    func testNot() throws {
        let code = """
        import StandardLib;
        
        main {
            var n:bool = false;
        
            return not @flip($n);
        }
        
        function flip(n:bool) returns bool {
            return $n;
        }
        """
        
        let result = try GraceRuntime.shared.run(program: code)
        
        XCTAssert(result?.bool == true)
    }
    
    func testBlockQuote() throws {
        let code = """
        import StandardLib;
        
        main {
            var n:string = 
        "Line 1
        Line 2
        Line 3";
        
            call @printf("Output: {0}", [$n]);
        
            return true;
        }
        """
        
        let result = try GraceRuntime.shared.run(program: code)
        
        XCTAssert(result?.bool == true)
    }
    
    func testCompileSegment() throws {
        let code = """
        import StandardLib;
        
        function Card10.OnItemA() returns string {
            return "Item A";
        }
        """
        
        var exe = try GraceCompiler.shared.compile(program: code)
        
        let library = """
        function OnItemB() returns string {
            return "Item B";
        }
        """
        
        exe = try GraceCompiler.shared.compileSegment(executable: exe, programSegment: library)
        
        var result = try GraceRuntime.shared.evaluate(script: "@Card10.OnItemA()", against: exe)
        
        XCTAssert(result?.string == "Item A")
        
        result = try GraceRuntime.shared.evaluate(script: "@OnItemB()", against: exe)
        
        XCTAssert(result?.string == "Item B")
    }
    
    func testPassStructureOut() throws {
        let code = """
        import StandardLib;
        
        struct Position {
            x:int,
            y:int
        }
        
        func SendPosn() returns struct {
            var posn:struct Position = new Position(x:100, y:50);
        
            return $posn;
        }
        """
        
        let exe = try GraceCompiler.shared.compile(program: code)
        
        let result = try GraceRuntime.shared.execute(function: "SendPosn", against: exe)
        
        if let posn = result?.toStructure() {
            XCTAssert(posn.property("x").int == 100)
        }
    }
    
    func testPassStructureIn() throws {
        let code = """
        import StandardLib;
        
        struct Position {
            x:int,
            y:int
        }
        
        func AddPosn(posn:struct) returns int {
            return ($posn~x + $posn~y);
        }
        """
        
        do {
            let exe = try GraceCompiler.shared.compile(program: code)
            
            var posn:GraceContainer.GraceStructure = [:]
            posn.setProperty("x", value: 100)
            posn.setProperty("y", value: 50)
            
            let param = GraceVariable(name: "Position", value: posn)
            
            let result = try GraceRuntime.shared.execute(function: "AddPosn", against: exe, with: [param])
            
            XCTAssert(result?.int == 150)
        } catch {
            print("ERROR: \(error.localizedDescription)")
        }
        
    }
    
    func testCompileChain() throws {
        let code = """
        import StandardLib;
        
        var hello:string = "Hi there";
        
        var someVar:string;
        
        func OnItemA() returns string {
            return "Item A";
        }
        """
        
        let baseExe = try GraceCompiler.shared.compile(program: code)
        
        let library = """
        import StandardLib;
        
        func OnItemB() returns string {
            return $hello;
        }
        
        on ItemC() returns string begin
            define first as string equals "Hello ";
            define last as string equals "World!";
        
            return ($first plus $last);
        end
        """
        
        let exe = try GraceCompiler.shared.compile(program: library, against: baseExe)
        
        var result = try GraceRuntime.shared.execute(function: "OnItemA", against: exe)
        
        XCTAssert(result?.string == "Item A")
        
        result = try GraceRuntime.shared.execute(function: "OnItemB", against: exe)
        
        XCTAssert(result?.string == "Hi there")
        
        result = try GraceRuntime.shared.execute(function: "ItemC", against: exe)
        
        XCTAssert(result?.string == "Hello World!")
        
        let code2 = """
        import StandardLib;
        
        var hello:string = "Hi there";
        
        var someVar:string;
        
        func OnItemA() returns string {
            return "Item A+";
        }
        """
        
        try GraceCompiler.shared.recompile(executable: baseExe, program: code2)
        
        result = try GraceRuntime.shared.execute(function: "OnItemA", against: exe)
        
        XCTAssert(result?.string == "Item A+")
    }
    
    func testAnyVar() throws {
        let code = """
        import StandardLib;
        
        on SayHi returns string begin
            define first equals "Hello ";
            define last equals "World!";
        
            return ($first plus $last);
        end
        """
        
        let exe = try GraceCompiler.shared.compile(program: code)
        
        let result = try GraceRuntime.shared.execute(function: "SayHi", against: exe)
        
        XCTAssert(result?.string == "Hello World!")
    }
    
    func testEmptyStringA() throws {
        let code = """
        import StandardLib;
        
        main {
            var n:string = 'xyz';
        
            return ($n != '');
        }
        """
        
        let result = try GraceRuntime.shared.run(program: code)
        
        XCTAssert(result?.bool == true)
    }
    
    func testEmptyStringB() throws {
        let code = """
        import StandardLib;
        
        main {
            var n:string = '';
        
            return $n;
        }
        """
        
        let result = try GraceRuntime.shared.run(program: code)
        let text = result?.string
        
        XCTAssert(text == "")
    }
    
    func testComplex() throws {
        let code = """
        import StandardLib;
        import StringLib;
        
        main {
            var n:int = 1;
            var dir:string = ' ';
            var tumbler:int = 0;
            var comboA:string = '';
            var comboB:string = '';
            var comboC:string = '';
        
            if ($dir = ' ') {
                let $dir = 'L';
            } else {
                if ($dir != 'L') {
                    increment $n;
                    let $dir = 'L';
                }
            }
            call @print($dir);
        
            if ($n > 3) {
                let $n = 1;
            }
            call @print($n);
        
            decrement $tumbler;
            if ($tumbler < 0) {
                let $tumbler = 9;
            }
            call @print($tumbler);
        
            var value:string = @format("{0}{1}", [$tumbler, $dir]);
            call @print($value);
            switch $n {
                case 1 {
                    let $comboA = $value;
                }
                case 2 {
                    let $comboB = $value;
                }
                case 3 {
                    let $comboC = $value;
                }
            }
        
            var key:string = @format("{0} {1} {2}", [$comboA, $comboB, $comboC]);
            call @print($key);
            return $comboA;
        }
        """
        
        let result = try GraceRuntime.shared.run(program: code)
        let text = result?.string
        
        XCTAssert(text == "9L")
    }
}
