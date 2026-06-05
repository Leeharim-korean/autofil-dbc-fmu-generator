#include "fmu_can_1.h"
#include "string.h"

/*
 * CAN FD DLC to actual data length mapping (ISO 11898-1:2015)
 * DLC 0-8: data length = DLC
 * DLC 9-15: data length = 12, 16, 20, 24, 32, 48, 64
 */
static const int canfd_dlc_to_len[] = {
    0, 1, 2, 3, 4, 5, 6, 7, 8,
    12, 16, 20, 24, 32, 48, 64
};

static int get_data_length(int fd, int dlc)
{
    if (dlc < 0) return 0;
    if (fd == 1)
    {
        if (dlc > 15) dlc = 15;
        return canfd_dlc_to_len[dlc];
    }
    else
    {
        if (dlc > 8) dlc = 8;
        return dlc;
    }
}

int sim_step_us;
int can_bit_time_ns;
int canfd_bit_time_ns;

can_arbi_info_t can_arbi_info;

TxState_t tx_state;
can_frame_t tx_can_frame;
int tx_delay_cnt;
int tx_delay;
int intermission_delay_cnt;
int intermission_delay;

int insert_can_frame(can_frame_t *p_can_frame)
{
    int ret;

    if(can_arbi_info.frame_num == 0)
    {
        memcpy(&can_arbi_info.frame_buf[0], p_can_frame, sizeof(can_frame_t));
        can_arbi_info.frame_num++;
	
	    ret = 0;
    }
    else if((can_arbi_info.frame_num > 0) && (can_arbi_info.frame_num < CAN_ARBI_FRAME_MAXLEN))
    {
        int target_node_num = can_arbi_info.frame_num + 1;
        int parent_node_num = target_node_num / 2;

        while(parent_node_num != 0)
        {
            if(can_arbi_info.frame_buf[parent_node_num-1].id > p_can_frame->id)
            {
                memcpy(&can_arbi_info.frame_buf[target_node_num-1], &can_arbi_info.frame_buf[parent_node_num-1], sizeof(can_frame_t));
                target_node_num = parent_node_num;
                parent_node_num = target_node_num / 2;
            }
            else
            {
                break;
            }
        }
		
        memcpy(&can_arbi_info.frame_buf[target_node_num-1], p_can_frame, sizeof(can_frame_t));
        can_arbi_info.frame_num++;
		
        ret = 0;
    }
    else
    {
        ret = 1;
    }

    return ret;
}

int remove_can_frame(can_frame_t *p_can_frame)
{
    int ret;
	
    if((can_arbi_info.frame_num > 0) && (can_arbi_info.frame_num <= CAN_ARBI_FRAME_MAXLEN))
    {
        memcpy(p_can_frame, &can_arbi_info.frame_buf[0], sizeof(can_frame_t));
        can_arbi_info.frame_num--;

        int target_node_num = 1;
        int child_node_left_num = target_node_num * 2;
        int child_node_right_num = (target_node_num * 2) + 1;

        while(!(child_node_left_num > can_arbi_info.frame_num))
        {
            if(child_node_right_num > can_arbi_info.frame_num)
            {
                if(can_arbi_info.frame_buf[child_node_left_num-1].id < can_arbi_info.frame_buf[can_arbi_info.frame_num].id)
                {
                    memcpy(&can_arbi_info.frame_buf[target_node_num-1], &can_arbi_info.frame_buf[child_node_left_num-1], sizeof(can_frame_t));
                    target_node_num = child_node_left_num;
                }
                else
                {
                    break;
                }
            }
            else
            {
                if(can_arbi_info.frame_buf[child_node_left_num-1].id < can_arbi_info.frame_buf[child_node_right_num-1].id)
                {
                    if(can_arbi_info.frame_buf[child_node_left_num-1].id < can_arbi_info.frame_buf[can_arbi_info.frame_num].id)
                    {
                        memcpy(&can_arbi_info.frame_buf[target_node_num-1], &can_arbi_info.frame_buf[child_node_left_num-1], sizeof(can_frame_t));
                        target_node_num = child_node_left_num;
                    }
                    else
                    {
                        break;
                    }
                }
                else
                {
                    if(can_arbi_info.frame_buf[child_node_right_num-1].id < can_arbi_info.frame_buf[can_arbi_info.frame_num].id)
                    {
                        memcpy(&can_arbi_info.frame_buf[target_node_num-1], &can_arbi_info.frame_buf[child_node_right_num-1], sizeof(can_frame_t));
                        target_node_num = child_node_right_num;
                    }
                    else
                    {
                        break;
                    }
                }
            }

            child_node_left_num = target_node_num * 2;
            child_node_right_num = (target_node_num * 2) + 1;
        }
		
        memcpy(&can_arbi_info.frame_buf[target_node_num-1], &can_arbi_info.frame_buf[can_arbi_info.frame_num], sizeof(can_frame_t));
		
        ret = 0;
    }
    else
    {
        ret = 1;
    }

    return ret;
}

void fmu_can_init(int fixedstep_us, int can_speed_bps, int canfd_speed_bps)
{
    sim_step_us = fixedstep_us;
    can_bit_time_ns = 1000000000 / can_speed_bps;
    canfd_bit_time_ns = 1000000000 / canfd_speed_bps;

    can_arbi_info.frame_num = 0;

    tx_state = Idle;    
    tx_delay_cnt = 0;
    tx_delay = 0;
    intermission_delay_cnt = 0;
    intermission_delay = 0;

    tx_can_frame.sof = 0;
    tx_can_frame.id = 0;
    tx_can_frame.fd = 0;
    tx_can_frame.brs = 0;
    tx_can_frame.dlc = 0;
    tx_can_frame.data[0] = 0;
}

int fmu_can_arbitration(int sof, int id, int fd, int brs, int dlc, const unsigned char *data)
{
    can_frame_t new_can_frame;
    int ret;

    if(sof == 1)
    {
        printf("id in CAN BUS FMU : %d (0x%x)\n", id, id);
        printf("fd in CAN BUS FMU : %d, brs: %d\n", fd, brs);
        printf("dlc in CAN BUS FMU : %d\n", dlc);
        new_can_frame.sof = sof;
        new_can_frame.id = id;
        new_can_frame.fd = fd;
        new_can_frame.brs = brs;
        new_can_frame.dlc = dlc;
        memcpy(new_can_frame.data, data, strlen(data)+1);

        ret = insert_can_frame(&new_can_frame);
    }
    else
    {
        // No CAN Frame
        ret = 0;
    }

    return ret;
}

int fmu_can_transmit(int *sof, int *id, int *fd, int *brs, int *dlc, unsigned char *data)
{
    int ret;
    int frame_time_us;
    int intermission_time_us;
    int tx_data_set = 0;
    int arbi_bits;
    int data_phase_bits;
    int trailing_bits;
    int data_bit_time_ns;

    if(tx_state == Transmit)
    {
        tx_delay_cnt++;
        if(tx_delay_cnt >= tx_delay)
        {
            *sof = tx_can_frame.sof;
            *id = tx_can_frame.id;
            *fd = tx_can_frame.fd;
            *brs = tx_can_frame.brs;
            *dlc = tx_can_frame.dlc;

            memcpy(data, tx_can_frame.data, strlen(tx_can_frame.data)+1);

            tx_data_set = 1;
            tx_delay_cnt = 0;
            tx_delay = 0;

            intermission_time_us = (3 * can_bit_time_ns) / 1000;
            intermission_delay = intermission_time_us / sim_step_us;
            if((intermission_time_us % sim_step_us) != 0)
            {
                intermission_delay = intermission_delay + 1;
            }
            intermission_delay_cnt = 0;
            tx_state = Intermission;
        }
        else
        {
            // Tx Delay
        }
    }
    else if(tx_state == Intermission)
    {
        intermission_delay_cnt++;
        if(intermission_delay_cnt >= intermission_delay)
        {
            intermission_delay_cnt = 0;
            intermission_delay = 0;
            tx_state = Idle;
        }
        else
        {
            // Intermission Delay
        }
    }

    if(tx_state == Idle)
    {
        ret = remove_can_frame(&tx_can_frame);

        if(ret != 0)
        {
            // No Pending CAN Frame
        }
        else
        {
            if(tx_can_frame.fd == 1)
            {
                /*
                 * CAN FD frame timing calculation
                 *
                 * Arbitration phase (nominal bit rate):
                 *   Standard: SOF(1) + ID(11) + RRS(1) + IDE(1) + FDF(1) + r0(1) + BRS(1) = 17 bits
                 *   Extended: SOF(1) + ID(11) + RRS(1) + IDE(1) + extID(18) + FDF(1) + r0(1) + BRS(1) = 35 bits
                 *
                 * Data phase (fast bit rate if BRS=1, nominal if BRS=0):
                 *   ESI(1) + DLC(4) + DATA(0-64 bytes) + Stuff count(4) + CRC(21) + CRC delimiter(1)
                 *   = 31 + (data_length * 8) bits
                 *   Note: DLC 9-15 maps to 12,16,20,24,32,48,64 bytes (ISO 11898-1)
                 *
                 * Trailing phase (back to nominal bit rate):
                 *   ACK slot(1) + ACK delimiter(1) + EOF(7) = 9 bits
                 */

                /* Arbitration phase (nominal rate) */
                arbi_bits = (tx_can_frame.id > 0x7ff) ? 35 : 17;
                frame_time_us = (arbi_bits * can_bit_time_ns) / 1000;

                /* Data phase: ESI + DLC + DATA + stuff count + CRC + CRC delimiter */
                data_phase_bits = 1 + 4 + (get_data_length(1, tx_can_frame.dlc) * 8) + 4 + 21 + 1;

                /* Select bit rate for data phase based on BRS flag */
                data_bit_time_ns = (tx_can_frame.brs == 1) ? canfd_bit_time_ns : can_bit_time_ns;
                frame_time_us += (data_phase_bits * data_bit_time_ns) / 1000;

                /* Trailing phase: ACK slot + ACK delim + EOF (nominal rate) */
                trailing_bits = 9;
                frame_time_us += (trailing_bits * can_bit_time_ns) / 1000;
            }
            else
            {
                /*
                 * Classic CAN frame: all bits at nominal rate
                 *
                 * Standard (11-bit ID):
                 *   SOF(1) + ID(11) + RTR(1) + IDE(1) + r(1) + DLC(4)
                 *   + DATA(0~8 bytes) + CRC(15) + DEL(1) + ACK(1) + DEL(1) + EOF(7)
                 *   = 44 + (dlc * 8) bits
                 *
                 * Extended (29-bit ID):
                 *   SOF(1) + ID(11) + SRR(1) + IDE(1) + extID(18) + RTR(1) + r0(1) + r1(1) + DLC(4)
                 *   + DATA(0~8 bytes) + CRC(15) + DEL(1) + ACK(1) + DEL(1) + EOF(7)
                 *   = 64 + (dlc * 8) bits
                 */
                arbi_bits = (tx_can_frame.id > 0x7ff) ? 64 : 44;
                arbi_bits = arbi_bits + (get_data_length(0, tx_can_frame.dlc) * 8);
                frame_time_us = (arbi_bits * can_bit_time_ns) / 1000;
            }

            tx_delay = frame_time_us / sim_step_us;
            if((frame_time_us % sim_step_us) != 0)
            {
                tx_delay = tx_delay + 1;
            }

            tx_delay_cnt = 0;
            tx_state = Transmit;
        }
    }

    if(tx_data_set != 1)
    {
        *sof = 0;
        *id = 0;
        *fd = 0;
        *brs = 0;
        *dlc = 0;
        data[0] = 0;
    }

    return 0;
}
