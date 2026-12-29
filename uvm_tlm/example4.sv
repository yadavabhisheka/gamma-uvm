//uvm_tlm_fifo #(pkt_t) sits between a put_port and a get_port 
//(just like a mailbox!). It exposes put_export and get_export automatically


`include "uvm_macros.svh"
import uvm_pkg::*;

 class pkt_t extends uvm_object;
    `uvm_object_utils(pkt_t)
    rand bit[7:0]data;
    rand bit[7:0]addr;

    function new(string name = "pkt_t");
        super.new(name);
    endfunction

    function string convert2string();
        return $sformatf("addr=0x%02h , data=0x%02h",addr,data);
    endfunction
 endclass

class producer extends uvm_component;
    `uvm_component_utils(producer)

    uvm_blocking_put_port #(pkt_t) put_port;

    function new(string name = "producer",uvm_component parent = null);
        super.new(name,parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        put_port = new("put_port",this);
    endfunction

    task run_phase(uvm_phase phase);
        pkt_t p;
        phase.raise_objection(this);
        repeat(3)begin
            p = pkt_t::type_id::create("p");
            assert(p.randomize());
            `uvm_info("PROD", $sformatf("Sending: %s",p.convert2string()),UVM_LOW);
            put_port.put(p); 
            #5ns;
        end
        phase.drop_objection(this);
    endtask

endclass

class consumer extends uvm_component;
    `uvm_component_utils(consumer)

    uvm_blocking_get_port #(pkt_t) get_port;

    function new(string name = "consumer",uvm_component parent = null);
        super.new(name,parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        get_port = new("get_port",this);
    endfunction

    task run_phase(uvm_phase phase);
        pkt_t p;
        phase.raise_objection(this);
        repeat(3) begin
           get_port.get(p) ;
           `uvm_info("CONS", $sformatf("Pulled: %s",p.convert2string()),UVM_LOW)
            #15ns;
        end
        phase.drop_objection(this);
    endtask
endclass

class my_env extends uvm_env;
    `uvm_component_utils(my_env)
    producer prod;
    consumer cons;
    uvm_tlm_fifo #(pkt_t) fifo;
    function new(string name="my_env",uvm_component parent = null);
        super.new(name,parent);        
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        prod = producer::type_id::create("prod",this);
        cons = consumer::type_id::create("cons",this);
        fifo = new("fifo",this,4);        
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        cons.get_port.connect(fifo.get_export);
        prod.put_port.connect(fifo.put_export);        
    endfunction
    task run_phase(uvm_phase phase);
    forever begin
        `uvm_info("FIFO_MON",
                  $sformatf("used=%0d / size=%0d (empty=%0b full=%0b)",
                            fifo.used(), fifo.size(), fifo.is_empty(), fifo.is_full()),
                  UVM_LOW)
        #5ns;
    end
endtask

endclass

class my_test extends uvm_test;
    `uvm_component_utils(my_test)
    my_env env;

    function new(string name="my_test",uvm_component parent = null);
        super.new(name,parent);        
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = my_env::type_id::create("env",this);
    endfunction
endclass

module tb_top;
    initial begin
        run_test("my_test"); 
    end
endmodule