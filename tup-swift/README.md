# TarsKit 二进制编解码

使用 Swift 5.7 或更高版本。将此目录作为本地 Swift Package 加入项目，在目标中链接 TarsKit，并加入 tarsc 生成的 Swift 文件。

```sh
swift test
tarsc --swift_out=codec_only:gen Sample.tars
```

例如 Sample.tars 中定义了以下结构体。

```text
module Demo {
    struct Msg {
        0 require int id;
        1 optional int priority = 5;
    };
};
```

在同一目标中加入 `gen/Demo/SampleTypes.swift` 后可直接编解码。

```swift
import TarsKit

let output = TarsOutputStream()
try Msg(id: 42, priority: 5).writeTo(output)
var copy = Msg()
try copy.readFrom(TarsInputStream(output.data))
assert(copy.id == 42 && copy.priority == 5)
```

生成器按 tag 写入结构体字段，省略等于缺省值的可选标量。解码缺失字段时恢复 IDL 缺省值。当前运行库支持有符号与无符号整数、布尔、浮点、UTF-8 字符串和 SIMPLE_LIST 格式的字节向量。输入流按升序读取 tag，可跳过上述类型的未知字段。枚举、嵌套结构、通用容器、TUP 包封装和 RPC 暂未支持。每条独立报文使用新的流实例。
