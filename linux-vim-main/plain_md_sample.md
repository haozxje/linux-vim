0 Contents
    - 1 Overview
        - 1.1 Scope of the sample
        - 1.2 Reading tip
    - 2 Header format
        - 2.1 Packet layout
            - 2.1.1 VLAN tag
            - 2.1.2 Length field
                - 2.1.2.1 Detail
    - 3 Config example
        - 3.1 Register snippet
        - 3.2 Picture
    - 4 Open issues

1 Overview
    This sample shows the plain text note format. The file has the .md extension but
    contains no markdown syntax at all.

    1.1 Scope of the sample
        - Shows heading numbering and indentation.
        - Shows aligned plain text tables.
        - Shows a code block wrapped in ``` fences (the only markdown syntax allowed here, code only).

    1.2 Reading tip
        - Open in VS Code or Vim with foldmethod=indent and shiftwidth=4.
        - Each heading folds over its own content.

2 Header format

    2.1 Packet layout
        The frame is parsed from the destination MAC towards the payload.

        STT | Field  | Size | Note
        ----+--------+------+--------------------------------
        1.  | DMAC   | 6 B  | destination MAC address
        2.  | SMAC   | 6 B  | source MAC address
        3.  | VLAN   | 4 B  | optional, up to 4 tags
        4.  | ETYPE  | 2 B  | ethertype or length field

        2.1.1 VLAN tag
            One 802.1Q tag, MSB to LSB:

            TPID 16 b | PRI 3 b | CFI 1 b | VID 12 b

            - TPID defaults to 0x8100; 0x88a8 is accepted too.
            - The parser keeps at most three tags in Header_i.
            - A fourth tag sets the more_than_3_vlan_tags_flg error bit.

        2.1.2 Length field
            When the ethertype value is below 0x0600 it is a length and an LLC
            header follows.

            2.1.2.1 Detail
                - Sub point one, indented one more level.
                - Sub point two.

3 Config example

    3.1 Register snippet
        The block below is code, wrapped in ``` fences.

        ```text
        cfg = 0
        cfg[0] = 1          parser enable
        cfg[7:4] = 0x3      mode
        ```

    3.2 Picture
        [image: S05_parse_flow.png]

4 Open issues

    STT | Item                                 | Owner
    ----+--------------------------------------+-----------
    1.  | TPID mask is not written in the spec | design
    2.  | counter width unclear                | DE
