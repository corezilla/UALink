`timescale 1ns/1ps
// C11 private Ethernet debug frame store. Not a UALink wire codec.
module ualink_frame_cdc #(
    parameter integer SLOT_COUNT=16,
    parameter bit DROP_WHEN_FULL=0,
    parameter integer SA=$clog2(SLOT_COUNT)
)(
    input wire arst,wr_clk,rd_clk,
    input wire s_valid,
    output wire s_ready,
    input wire [383:0] s_data,
    input wire [47:0] s_keep,
    input wire s_last,s_error,
    output wire m_valid,
    input wire m_ready,
    output wire [383:0] m_data,
    output wire [47:0] m_keep,
    output wire m_last,
    output wire wr_active,rd_active,
    output reg wr_fault,rd_fault,
    output reg [31:0] wr_published,wr_dropped,wr_drop_bad,wr_drop_no_slot,wr_drop_resync,rd_delivered,
    output reg [SLOT_COUNT-1:0] wr_busy_slots
);
    localparam integer DW=16+SA;
    wire wr_rst,rd_rst;
    xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1))
        wr_reset(.src_arst(arst),.dest_clk(wr_clk),.dest_arst(wr_rst));
    xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1))
        rd_reset(.src_arst(arst),.dest_clk(rd_clk),.dest_arst(rd_rst));

    // FIFO rst is synchronous in its WRITE domain, unlike the immediate
    // asynchronous control quarantine above. Both edges pass a synchronizer.
    wire fifo_wr_reset,fifo_rd_reset;
    xpm_cdc_sync_rst #(.DEST_SYNC_FF(3),.INIT(1),.INIT_SYNC_FF(1),.SIM_ASSERT_CHK(1))
        fifo_wr_reset_sync(.src_rst(arst),.dest_clk(wr_clk),.dest_rst(fifo_wr_reset));
    xpm_cdc_sync_rst #(.DEST_SYNC_FF(3),.INIT(1),.INIT_SYNC_FF(1),.SIM_ASSERT_CHK(1))
        fifo_rd_reset_sync(.src_rst(arst),.dest_clk(rd_clk),.dest_rst(fifo_rd_reset));

    wire desc_full,desc_empty,desc_wbusy,desc_rbusy,free_full,free_empty,free_wbusy,free_rbusy;
    reg commit_valid;
    reg [DW-1:0] commit_data;
    wire [DW-1:0] desc_data;
    wire [SA-1:0] free_data;
    wire desc_push=commit_valid && wr_active && !wr_fault && !desc_full;
    wire desc_pop,free_push;
    wire free_pop=wr_active && !free_empty;
    wire [SA-1:0] free_in;
    assign wr_active=!wr_rst && !fifo_wr_reset && !desc_wbusy && !free_rbusy;
    assign rd_active=!rd_rst && !fifo_rd_reset && !desc_rbusy && !free_wbusy;
    xpm_fifo_async #(.FIFO_MEMORY_TYPE("distributed"),.FIFO_WRITE_DEPTH(32),
        .WRITE_DATA_WIDTH(DW),.READ_DATA_WIDTH(DW),.WR_DATA_COUNT_WIDTH(6),.RD_DATA_COUNT_WIDTH(6),
        .READ_MODE("fwft"),.FIFO_READ_LATENCY(0),.CDC_SYNC_STAGES(3),.RELATED_CLOCKS(0),
        .SIM_ASSERT_CHK(1),.EN_SIM_ASSERT_ERR("fatal"),.USE_ADV_FEATURES("0000")) descriptors (
        .rst(fifo_wr_reset),.wr_clk(wr_clk),.wr_en(desc_push),.din(commit_data),.full(desc_full),.wr_rst_busy(desc_wbusy),
        .rd_clk(rd_clk),.rd_en(desc_pop),.dout(desc_data),.empty(desc_empty),.rd_rst_busy(desc_rbusy),
        .sleep(1'b0),.injectsbiterr(1'b0),.injectdbiterr(1'b0),.prog_full(),.wr_data_count(),.overflow(),
        .almost_full(),.wr_ack(),.prog_empty(),.rd_data_count(),.underflow(),.almost_empty(),.data_valid(),.sbiterr(),.dbiterr());
    xpm_fifo_async #(.FIFO_MEMORY_TYPE("distributed"),.FIFO_WRITE_DEPTH(32),
        .WRITE_DATA_WIDTH(SA),.READ_DATA_WIDTH(SA),.WR_DATA_COUNT_WIDTH(6),.RD_DATA_COUNT_WIDTH(6),
        .READ_MODE("fwft"),.FIFO_READ_LATENCY(0),.CDC_SYNC_STAGES(3),.RELATED_CLOCKS(0),
        .SIM_ASSERT_CHK(1),.EN_SIM_ASSERT_ERR("fatal"),.USE_ADV_FEATURES("0000")) releases (
        .rst(fifo_rd_reset),.wr_clk(rd_clk),.wr_en(free_push),.din(free_in),.full(free_full),.wr_rst_busy(free_wbusy),
        .rd_clk(wr_clk),.rd_en(free_pop),.dout(free_data),.empty(free_empty),.rd_rst_busy(free_rbusy),
        .sleep(1'b0),.injectsbiterr(1'b0),.injectdbiterr(1'b0),.prog_full(),.wr_data_count(),.overflow(),
        .almost_full(),.wr_ack(),.prog_empty(),.rd_data_count(),.underflow(),.almost_empty(),.data_valid(),.sbiterr(),.dbiterr());

    (* ram_style="block" *) reg [383:0] memory [0:SLOT_COUNT*32-1];
    reg [SA-1:0] cursor,frame_slot;
    reg frame_open,frame_owned,synced;
    reg [1:0] frame_reason;
    reg [5:0] frame_offset;
    wire first=!frame_open;
    wire can_own=synced && !wr_fault && !wr_busy_slots[cursor];
    wire own=first?can_own:frame_owned;
    wire [SA-1:0] slot=first?cursor:frame_slot;
    wire [5:0] offset=first?6'd0:frame_offset;
    wire [1:0] reason=first?(!synced?2'd1:(wr_fault?2'd3:(!can_own?2'd2:2'd0))):frame_reason;
    assign s_ready=wr_active && (DROP_WHEN_FULL || (!wr_fault && (frame_open || can_own)));
    wire take=s_valid && s_ready;
    reg p_valid,p_first,p_last,p_error,p_owned,p_store;
    reg [1:0] p_reason;
    reg [SA-1:0] p_slot;
    reg [SA+4:0] p_address;
    reg [383:0] p_data;
    reg [47:0] p_keep;
    always @(posedge wr_clk) if(!wr_rst && p_store) memory[p_address]<=p_data;

    // Input capture, local bank reservation, and streaming metadata parser.
    reg v_valid,v_first,v_last,v_error,v_owned,v_legal;
    reg [1:0] v_reason;
    reg [SA-1:0] v_slot;
    reg [5:0] v_bytes;
    reg [15:0] frame_bytes;
    reg frame_bad;
    function automatic [3:0] byte_count(input [7:0] keep);
        case(keep)
            8'h00:byte_count=0;8'h01:byte_count=1;8'h03:byte_count=2;8'h07:byte_count=3;
            8'h0f:byte_count=4;8'h1f:byte_count=5;8'h3f:byte_count=6;8'h7f:byte_count=7;
            8'hff:byte_count=8;default:byte_count=15;
        endcase
    endfunction
    reg [3:0] counts[0:5];
    reg keep_ok,tail_seen;
    reg [5:0] bytes_now;
    always @* begin
        keep_ok=1;tail_seen=0;
        for(integer j=0;j<6;j=j+1)begin
            counts[j]=byte_count(p_keep[j*8+:8]);
            if(counts[j]==15 || (tail_seen && p_keep[j*8+:8]!=0))keep_ok=0;
            if(p_keep[j*8+:8]!=8'hff)tail_seen=1;
        end
        bytes_now=(6'(counts[0])+6'(counts[1]))+(6'(counts[2])+6'(counts[3]))+(6'(counts[4])+6'(counts[5]));
        if(p_keep==0 || (!p_last && p_keep!={48{1'b1}}))keep_ok=0;
    end
    wire [16:0] length_now=(v_first?17'd0:{1'b0,frame_bytes})+{11'd0,v_bytes};
    wire bad_now=(!v_first && frame_bad) || v_error || !v_legal || length_now>1514 || (v_last && length_now<60);
    always @(posedge wr_clk or posedge wr_rst) begin
        if(wr_rst)begin
            cursor<=0;frame_slot<=0;frame_open<=0;frame_owned<=0;frame_reason<=0;frame_offset<=0;
            synced<=!DROP_WHEN_FULL;wr_busy_slots<=0;wr_fault<=0;
            p_valid<=0;p_store<=0;p_first<=0;p_last<=0;p_error<=0;p_owned<=0;p_reason<=0;p_slot<=0;p_address<=0;
            v_valid<=0;v_first<=0;v_last<=0;v_error<=0;v_owned<=0;v_legal<=0;v_reason<=0;v_slot<=0;v_bytes<=0;
            frame_bytes<=0;frame_bad<=0;commit_valid<=0;commit_data<=0;
            wr_published<=0;wr_dropped<=0;wr_drop_bad<=0;wr_drop_no_slot<=0;wr_drop_resync<=0;
        end else begin
            p_valid<=take;p_store<=take && own && offset<32;
            if(take)begin
                p_data<=s_data;p_keep<=s_keep;p_first<=first;p_last<=s_last;p_error<=s_error;
                p_owned<=own;p_reason<=reason;p_slot<=slot;p_address<={slot,offset[4:0]};
                frame_open<=!s_last;
                if(first)begin
                    frame_slot<=cursor;frame_owned<=can_own;frame_reason<=reason;
                    if(can_own)wr_busy_slots[cursor]<=1;
                end
                frame_offset<=offset<32?offset+1'b1:6'd32;
                if(s_last)begin
                    if(own)cursor<=cursor+1'b1;
                    synced<=1;frame_offset<=0;
                end
            end
            v_valid<=p_valid;
            if(p_valid)begin
                v_first<=p_first;v_last<=p_last;v_error<=p_error;v_owned<=p_owned;v_reason<=p_reason;v_slot<=p_slot;
                v_bytes<=bytes_now;v_legal<=keep_ok;
            end
            if(desc_push)begin commit_valid<=0;wr_published<=wr_published+1'b1;end
            if(free_pop)begin
                if(!wr_busy_slots[free_data])wr_fault<=1;
                wr_busy_slots[free_data]<=0;
            end
            if(v_valid)begin
                frame_bytes<=length_now>1514?16'd1515:length_now[15:0];frame_bad<=bad_now;
                if(v_last)begin
                    frame_bytes<=0;frame_bad<=0;
                    if(!v_owned || bad_now || wr_fault)begin
                        wr_dropped<=wr_dropped+1'b1;
                        if(v_owned)wr_busy_slots[v_slot]<=0;
                        if(!v_owned && v_reason==1)wr_drop_resync<=wr_drop_resync+1'b1;
                        else if(!v_owned && v_reason==2)wr_drop_no_slot<=wr_drop_no_slot+1'b1;
                        else wr_drop_bad<=wr_drop_bad+1'b1;
                    end else if(!commit_valid || desc_push)begin
                        commit_valid<=1;commit_data<={v_slot,length_now[15:0]};
                    end else wr_fault<=1;
                end
            end
        end
    end

    // Descriptor prefetch is independent of the data reader. Queue includes
    // in-flight synchronous RAM read so no unaccounted beat can arrive on stall.
    reg hold_valid,r_active,r_pending;
    reg [DW-1:0] hold_desc;
    reg [SA-1:0] r_slot,pend_slot;
    reg [15:0] remaining;
    reg [4:0] r_offset;
    reg [383:0] ram_out;
    reg pend_last;
    reg [47:0] pend_keep;
    reg [383:0] q_data[0:2];
    reg [47:0] q_keep[0:2];
    reg q_last[0:2];
    reg [SA-1:0] q_slot[0:2];
    reg [1:0] q_head,q_tail,q_count;
    wire issue=rd_active && !rd_fault && r_active && ({1'b0,q_count}+{2'b0,r_pending}<3);
    wire issue_last=remaining<=48;
    wire load_desc=hold_valid && (!r_active || (issue && issue_last));
    assign desc_pop=rd_active && !rd_fault && !desc_empty && (!hold_valid || load_desc);
    wire pop=m_valid && m_ready;
    assign m_valid=rd_active && !rd_fault && q_count!=0 && (!q_last[q_head] || !free_full);
    assign m_data=q_data[q_head];assign m_keep=q_keep[q_head];assign m_last=q_last[q_head];
    assign free_push=pop && q_last[q_head];assign free_in=q_slot[q_head];
    always @(posedge rd_clk) if(issue)ram_out<=memory[{r_slot,r_offset}];
    function automatic [1:0] bump(input [1:0] p);bump=p==2?2'd0:p+1'b1;endfunction
    always @(posedge rd_clk or posedge rd_rst)begin
        if(rd_rst)begin
            hold_valid<=0;hold_desc<=0;r_active<=0;r_pending<=0;r_slot<=0;pend_slot<=0;
            remaining<=0;r_offset<=0;pend_last<=0;pend_keep<=0;q_head<=0;q_tail<=0;q_count<=0;
            rd_fault<=0;rd_delivered<=0;
        end else begin
            if(desc_pop)begin hold_valid<=1;hold_desc<=desc_data;end
            else if(load_desc)hold_valid<=0;
            if(load_desc)begin
                if(hold_desc[15:0]<60 || hold_desc[15:0]>1514)rd_fault<=1;
                r_active<=1;r_slot<=hold_desc[DW-1:16];remaining<=hold_desc[15:0];r_offset<=0;
            end else if(issue)begin
                if(issue_last)begin r_active<=0;remaining<=0;end
                else begin remaining<=remaining-16'd48;r_offset<=r_offset+1'b1;end
            end
            r_pending<=issue;
            if(issue)begin
                pend_last<=issue_last;pend_slot<=r_slot;
                for(integer j=0;j<48;j=j+1)pend_keep[j]<=!issue_last || j<integer'(remaining);
            end
            if(r_pending)begin
                if(q_count==3 && !pop)rd_fault<=1;
                q_data[q_tail]<=ram_out;q_keep[q_tail]<=pend_keep;q_last[q_tail]<=pend_last;q_slot[q_tail]<=pend_slot;
                q_tail<=bump(q_tail);
            end
            if(pop)begin
                q_head<=bump(q_head);
                if(q_last[q_head])rd_delivered<=rd_delivered+1'b1;
            end
            case({r_pending,pop})
                2'b10:q_count<=q_count+1'b1;
                2'b01:q_count<=q_count-1'b1;
                default:;
            endcase
        end
    end
    // synthesis translate_off
    initial if(!(SLOT_COUNT==2 || SLOT_COUNT==4 || SLOT_COUNT==8 || SLOT_COUNT==16) || SA!=$clog2(SLOT_COUNT))
        $fatal(1,"unsupported frame profile slot count");
    // synthesis translate_on
endmodule
