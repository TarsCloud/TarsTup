[Read in English](README.en.md)

## 运行库选择与迁移

| 语言 | 推荐入口 |
| --- | --- |
| C、C#、Objective-C | 分别使用 [tup-c](tup-c/)、[tup-csharp](tup-csharp/) 和 [tup-oc](tup-oc/)。安装 [tarsc](https://github.com/TarsCloud/protoc) 对应别名后，可用 `tars2c`、`tars2cs` 和 `tars2oc` 生成编解码代码 |
| Swift | 使用 [tup-swift](tup-swift/) 的 TarsKit，配合 `tarsc --swift_out=codec_only:gen Sample.tars` 生成标量和字节向量编解码 |
| Windows C++ | 使用 [TarsCpp](https://github.com/TarsCloud/TarsCpp)。原来手工复制 `tup-windows-cpp` 头文件的工程需调整包含路径和构建配置 |
| Python 3 | 安装 [TarsPython](https://github.com/TarsCloud/TarsPython) 的 wheel，用 `tars2python --dir=gen Hello.tars` 重新生成代码 |
| PHP | 安装并启用 [phptars 扩展](https://github.com/TarsPHP/tars-extension)，使用 [tars2php](https://github.com/TarsPHP/tars2php) 的 Composer 入口生成代码 |

### 从纯 PHP 运行库迁移

独立的 [tup-php 历史版本](https://github.com/TarsCloud/TarsTup/tree/0ee48eae9ca7321e81991a8222e57d6e7c07906d/tup-php) 提供 `UniPacket` 和 `c_struct`。现有项目可按以下步骤迁移。

1. 在运行应用的 PHP 环境中启用 `phptars`，用 `php --ri phptars` 检查命令行环境。仅安装 Composer 包不会加载扩展。
2. 配置原始 IDL 和输出目录，运行 `php tars2php.php tars.proto.php`。生成的结构体继承 `TARS_Struct`，客户端通过 `tars-client` 调用扩展。
3. 将手写的 `UniPacket` 调用迁移到 `TUPAPI` 或生成的客户端。用历史报文和实际对端验证协议版本、字段及返回值。无法安装扩展的项目可暂时固定历史版本。


### 从 Python 2 迁移

本仓库已移除独立的 Python 2 实现。仍需读取旧包时，可从 [tup-python 历史版本](https://github.com/TarsCloud/TarsTup/tree/0ee48eae9ca7321e81991a8222e57d6e7c07906d/tup-python) 获取源码。

- 新 SDK 使用 `from tars.core import tarscore`。读取必填字段时，将 `packet.get(tarscore.int16, "aa")` 改为 `packet.get(tarscore.int16, "aa", True)`。
- 新版 TarsPython 默认发送 TUP v3。使用 `TarsUniPacket(2)` 发送旧版嵌套映射。`decode()` 可读取带长度前缀的 v2 和 v3 包，包括早期 Python 3 采用单层映射的 v2 包。服务端处理 sBuffer 时调用 `decode_payload(data, version)`。仍需用业务历史数据验证自定义类型名。

## 关于协议、Tars文件以及翻译工具的说明

**`TARS编码协议`、`TUP组包协议`、`TARS组包协议`三者之间的关系：**

- TARS编码协议是一种数据编解码规则，它将整形、枚举值、字符串、序列、字典、自定义结构体等数据类型按照一定的规则编码到二进制数据流中。对端接收到二进制数据流之后，按照相应的规则反序列化可得到原始数值。

- TARS编码协议使用一种叫做TAG的整型值(unsigned char)来标识变量，比如某个变量A的TAG值为100(该值由开发者自定义)，我们将变量值编码的同时，也将该TAG值编码进去。对端需要读取变量A的数值时，就到数据流中寻找TAG值为100的数据段，找到后按规则读出数据部分即是变量A的数值。

- TARS编码协议的定位是一套编码规则。tars协议序列化之后的数据不仅可以进行网络传输，同时还可以存储到数据库中。

- TUP组包协议是TARS编码协议的上层封装，定位为通信协议。它使用变量名作为变量的关键字，编码时，客户端将变量名打包到数据流中；解码时，对端根据变量名寻找对应的数据区，然后根据数据类型对该数据区进行反序列化得到原始数值。

- TUP组包协议内置一个TARS编码协议的Map类型，该Map的关键字就是变量名，Map的值是将变量的数据值经过TARS编码序列化的二进制数据。

- TUP组包协议封装的数据包可以直接发送给Tars服务端，而服务端可以直接反序列化得到原始值。

- TARS组包协议是对RequestPacket（请求结构体）和ResponsePacket（结果结构体）使用TARS编码协议封装的通信协议。结构体包含比如请求序列号、协议类型、RPC参数序列化之后二进制数据等重要信息。

