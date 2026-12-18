[点我看中文版本](README.md)

## Runtime selection and migration

| Language | Recommended runtime |
| --- | --- |
| C, C#, Objective-C | Use [tup-c](tup-c/), [tup-csharp](tup-csharp/) and [tup-oc](tup-oc/) respectively. Install the [tarsc](https://github.com/TarsCloud/protoc) aliases `tars2c`, `tars2cs` and `tars2oc` to generate codecs |
| Swift | Use [tup-swift](tup-swift/) with `tarsc --swift_out=codec_only:gen Sample.tars` for scalar and byte vector codecs |
| Windows C++ | Use [TarsCpp](https://github.com/TarsCloud/TarsCpp). Projects that copied headers from `tup-windows-cpp` need to update their include paths and build settings |
| Python 3 | Install the [TarsPython](https://github.com/TarsCloud/TarsPython) wheel and regenerate code with `tars2python --dir=gen Hello.tars` |
| PHP | Enable the [phptars extension](https://github.com/TarsPHP/tars-extension) and generate code through the [tars2php](https://github.com/TarsPHP/tars2php) Composer entry point |

### Migrating from pure PHP

The [archived tup-php runtime](https://github.com/TarsCloud/TarsTup/tree/0ee48eae9ca7321e81991a8222e57d6e7c07906d/tup-php) provided `UniPacket` and `c_struct`. To migrate existing applications, follow these steps.

1. Enable `phptars` in the application runtime. Check the CLI with `php --ri phptars`. Installing Composer packages alone does not load the extension.
2. Configure the original IDL and output directory, then run `php tars2php.php tars.proto.php`. Generated structs extend `TARS_Struct`. Clients call the extension through `tars-client`.
3. Port handwritten `UniPacket` calls to `TUPAPI` or the generated client. Check protocol versions, fields and return values against recorded packets and live peers. Projects unable to load extensions can temporarily pin the archived version.


### Migrating from Python 2

The standalone Python 2 implementation was removed. The [archived tup-python source](https://github.com/TarsCloud/TarsTup/tree/0ee48eae9ca7321e81991a8222e57d6e7c07906d/tup-python) remains available for decoding legacy packets.

- Import `from tars.core import tarscore`. For required fields, change `packet.get(tarscore.int16, "aa")` to `packet.get(tarscore.int16, "aa", True)`.
- TarsPython defaults to TUP v3. Use `TarsUniPacket(2)` for nested v2 maps. `decode()` accepts length-prefixed v2 and v3 frames, including early Python 3 flat v2 packets. Use `decode_payload(data, version)` for server-side sBuffer data. Verify custom type names against recorded traffic.

## Description of agreement, tars file, and translation tool

**How `TARS encoding protocol`, `TUP grouping protocol`, and `TARS grouping protocol` correlate to one another:**

- The TARS encoding protocol is a data encoding and decoding rule, which encodes data types such as shaping, enumerated values, strings, sequences, dictionaries, and custom structures into a binary data stream according to certain rules. After the peer gets the binary data stream, it can be deserialized according to the corresponding rules to get the original value.

- The TARS encoding protocol uses an integer value (unsigned char) called TAG to identify variables. For example, the TAG value of a variable A is 100 (the value is defined by the developer). When we encode the variable value, we also encode the TAG value. When the peer needs to read the value of variable A, it searches for the data segment with the TAG value of 100 in the data stream and then reads the data part according to the rules that are the value of variable A.

- The positioning of the TARS coding protocol is a set of coding rules. The data serialized by the tars protocol can not only be transmitted over the network but can also be stored in the database.

- The TUP packet protocol is the upper layer encapsulation of the TARS encoding protocol and is positioned as a communication protocol. It uses the variable name as the keyword of the variable. When encoding, the client packs the variable name into the data stream; when decoding, the peer finds the corresponding data area according to the variable name and then deserializes the data area according to the data type to get the original value.

- The TUP package protocol has a built-in map type of TARS encoding protocol. The keyword of the map is the variable name, and the value of the map is the binary data serialized by TARS encoding the data value of the variable.

- The data packets encapsulated by the TUP packet protocol can be sent directly to the Tars server, and the server can directly deserialize to get the original value.

- TARS packet protocol is a communication protocol encapsulated by the TARS encoding protocol for RequestPacket (request structure) and ResponsePacket (result structure). The structure contains important information such as request serial number, protocol type, and binary data after serialization of RPC param

