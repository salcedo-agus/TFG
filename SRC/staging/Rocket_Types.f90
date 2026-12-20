module rocket_types
    implicit none
    type Tank_t
        real(8) m_liq   ! [kg] Fuel or oxidizer mass
        real(8) rho_liq ! [kg/m^3] Fuel or oxidizer density
        real(8) v_liq   ! [m^3] Fuel or oxidizer volume
        
        integer Geometry      ! Indicates geometry of the tank 1=Cylindrical | 2=Spherical | 3=Toridal
        real(8) v_ullage      ! [m^3] Ulage volume needed for pressurizing the tank
        real(8) k_contraction ! Meassures the contraction of a cryogenic tank
        real(8) v_contraction ! [m^3] Contraction volume for cryogenic liquids
        real(8) v_total       ! [m^3] Total necessary tank volume
        real(8) dome_AR       ! Dome aspect ratio
        real(8) h_cyl         ! [m] Cylinder height
        real(8) Surface       ! [m^2] Tank surface area
        real(8) Max_Toroidal_Volume
        real(8) Circular_section_radius
        real(8) Tank_Volume

        real(8) k_shell       ! [kg/m^3] Meassures the amount of insulaton mass per tank volume
        real(8) m_shell       ! [kg] Tank mass
        real(8) k_insulation  ! [kg/m^2] Meassures the amount of insulaton mass per tank surface aera
        real(8) m_insulation  ! [kg] Insulation mass for cryogenic liquids 

        logical Spherical     ! Indicates if a tank is spherical

        real(8) liquid_volume_qmax   ! [m^3] Liquid volume at qmax
        real(8) liquid_mass_qmax     ! [kg] Liquid mass at qmax
        real(8) liqud_LP_CM_distance ! [m] Distance between tank lower point and liquid CM position (at qmax)
    end type Tank_t

    type Stage_t
        real(8) m_0           ! [kg] Initial mass of the partial rocket
        real(8) m_i           ! [kg] Initial mass of the stage
        real(8) m_f           ! [kg] Final or Empty mass of the partial rocket 
        real(8) m_L           ! [kg] Payload mass of the stage 
        real(8) m_s           ! [kg] Structure mass of the stage
        real(8) m_p           ! [kg] Usable propelant mass of the stage

        real(8) f_fuel_oxi    ! Fuel/Oxidizer mix ratio
        real(8) rho_f
        real(8) rho_ox
        real(8) m_p_total           ! [kg] Includes propelant masses not available for propulsion
        real(8) m_p_start_up        ! [kg] Propelant mass used for engine Start-Up
        real(8) m_p_aditional       ! [kg] Residual propelant mass, left in the tanks at engine cut-off 
        real(8) m_wiring            ! [kg] Wiring mass
        real(8) m_engines           ! [kg] Engines mass
        real(8) m_avionics          ! [kg] Avionics mass
        real(8) m_thrust_structure  ! [kg] Thrust structure mass
        real(8) A_thrust_structure  ! [m^2] Thrust structure area
        real(8) L_thrust_structure  ! [m] Thrust structure length
        real(8) m_aft_skirt         ! [kg] aft skirt mass
        real(8) A_aft_skirt         ! [m^2] aft structure area
        real(8) L_aft_skirt         ! [m] aft skirt length
        real(8) m_inter_tank_str    ! [kg] Intertank structure mass
        real(8) A_inter_tank_str    ! [m^2] Intertank structure area
        real(8) L_inter_tank_str    ! [m] Intertank structure length
        real(8) m_inter_stage_str   ! [kg] Inter stage structure mass
        real(8) A_inter_stage_str   ! [m^2] Inter stage structure surface area
        real(8) L_inter_stage_str   ! [m] Inter stage structure length
        
        ! Rocket%stage(1)%m_inter_stage_str = mass of the structure between stage 1 and 2
        real(8) bulk_density

        real(8) A_unpr_str    ! [m^2] Surface area of unpresurized structure 
        real(8) m_unpr_str    ! [kg] Mass of unpresurized structure

        type(Tank_t), dimension(2) :: Tank ! Proppelant tanks; 1 = fuel tank | 2 = oxidizer tank

        real(8) k_m    ! Mass ratio
        real(8) k_s    ! Structural ratio
        real(8) k_L    ! Payload ratio
        
        real(8) ISP    ! [] Specific impulse
        real(8) T      ! [N] Stage thrust
        real(8) m_dot  ! [kg/s] Stage mass flow
        real(8) t_burn ! [s] Stage burn time
        real(8) D_v    ! [km/s] Delta_v provided by the stage 
        real(8) nu_e   ! [km/s] Effective escape velocity 

        real(8) Diameter
        real(8) Length
    end type Stage_t 

    type Rocket_t
        integer number_of_stages
        type(Stage_t), allocatable :: stage(:)
        real(8) rm_0  ! Initial mass of the Rocket                
        real(8) rm_f  ! Final or Empty mass of the Rokcet
        real(8) rm_L  ! Payload mass of the Rocket
        real(8) rm_s  ! Structure mass of the Rocket
        real(8) rm_p  ! Propelant mass of the Rocket
        real(8) rm_avionics
        real(8) rm_wiring
        
        real(8) rk_m  ! Mass ratio
        real(8) rk_s  ! Structural ratio
        real(8) rk_L  ! Payload ratio

        real(8) rlength

        real(8) L_fairing

        real(8) rt_burn     ! Rocket burn time (ascent time)
        real(8) ISP_mean    ! Rocket mean ISP
        real(8) delta_v     ! [km/s]
        real(8) DV_loss     ! [km/s]
        real(8) nu_e_mean   ! Rocket mean exhaust velocity

        real(8) m_forward_skirt     ! [kg] Forward skirt mass
        real(8) A_forward_skirt     ! [m^2] Thrust structure area
        real(8) L_forward_skirt     ! [m] Forward skirt length

        real(8) first_stack_CM_qmax ! [m] CM position for the first stack at max q
        real(8) TVC_moment          ! [N*m] Maximum TVC moment
    end type Rocket_t  

    type Element_t
        real(8) LP_position ! [m]  Vertical position of the lowest point of the element
        real(8) CM          ! [m]  Centre Mass position
        real(8) mass        ! [kg] Mass
        logical point_mass  ! True = the mass is a point, not distributed
    end type
end module 
