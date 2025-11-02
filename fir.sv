// FIR 16 stages; 16 bit samples. Could be parameterised.

module fir (input logic signed [15:0] in,
       input logic input_ready, ck, rst ,
       output logic signed [15:0] out,
       output logic output_ready);

typedef logic signed [15:0] sample_array; //16 bits per sample
sample_array samples [0:15]; //tell number of samples

// generate coefficients from Octave/Matlab
// disp(sprintf('%d,',round(fir1(15,0.5)*32768)))

const sample_array coefficients [0:15] = //filter coeffients for fir: quantisation of 2^32
     '{-81, -134,  318, 645,
     -1257, -2262, 4522, 14633,
     14633, 4522, -2262,-1257,
     645, 318, -134, -81};

logic unsigned [3:0] address; //clog2 of 16 is 4

logic signed [31:0] sum;

typedef enum logic [1:0] {waiting, loading, processing, saving} state_type;
state_type state, next_state;
logic load, reset_accumulator, count;
//int present_count, next_count;

always_ff @(posedge ck) //register bank of 16*16bit registers: load coefficients from matlab
  if (load)
    begin
    for (int i=15; i >= 1; i--)
      samples[i] <= samples[i-1];
    samples[0] <= in;
    end
  
// accumulator register
always_ff @(posedge ck)
  if (reset_accumulator)
    sum <= '0;
  else
    sum <= sum + samples[address] * coefficients[address];
    
always_ff @(posedge ck)
  if (output_ready)
    out <= sum[30:15];
    
// address counter
always_ff @(posedge ck, posedge rst)
		if (rst)
			address <= 0;
		else if(count)
			begin
			//for (address = 0; address <= 15; address++) 
			address <= address + 1;
			end 
			
/* always_ff @(posedge ck, negedge rst)
	if (rst)
		address <= 0; 
	else
		address <= address + 1; */
// implement a synchronous counter that counts up through all 16 values of address
// when a count signal is true
/* always_ff @(posedge ck, negedge rst) 
	begin: 
		if (rst) 
			present_count <= 16;
		else
			present_count <= next_count;
	end
always_comb
	begin : C
next_count = present_count;
next_count = 16;
	if(count)
		next_count = present_count - 1; 
	end  */

/* output logic [15:0]q;
always_ff @(posedge ck, negedge rst)
	if (count)
		if (rst)
			q<=0;
		else
			q<=q+1; */
			
/* always_ff @(posedge ck, negedge rst) 
	begin
		if (rst) 
			present_count <= 16;
		else
			present_count <= next_count;
	end
always_comb
	begin 
	next_count = present_count;
	next_count = 16;
		if(count)
		next_count = present_count - 1; 
	end */
		
// controller state machine 
always_ff @(posedge ck, posedge rst)
	begin: SEQ
		if (rst) 
		begin
			state <= waiting;
			//present_count <= 16;
		end
		else
			state <= next_state;
			//present_count <= next_count;
	end
	
always_comb
	begin : COM
	reset_accumulator = '0;
	load = '0;
	count = '0;
	output_ready = '0;
	next_state = state;
	//next_count = present_count;
	unique case(state)
		waiting: begin
			reset_accumulator = '1;
			//next_count = 16;
				if(input_ready) 
					begin 
						next_state = loading;
					end
			end
				
		loading: begin
			load = '1;
			reset_accumulator = '1;
			next_state = processing;
			end
		
		processing: begin
			/* next_count = present_count - 1;
				if (present_count>0) */
				count = '1;
				if (address == 15) 
					begin
						next_state = saving;
					end
				else if (address < 15)
					begin	
						next_state = processing;
					end
			end
			
		saving: begin
			output_ready = '1;
			next_state = waiting;
			end
			
	default: next_state = waiting;		
	
	endcase
	end
// implement a state machine to control the FIR


endmodule


