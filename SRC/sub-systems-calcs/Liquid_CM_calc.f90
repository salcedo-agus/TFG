subroutine first_stage_liquid_center_mass_calculation(Rocket, t_maxq)
    use rocket_types
    implicit none
    type(Rocket_t) Rocket
    real(8), intent(in) :: t_maxq
    integer tank_index
    real(8) prop_spent                 ! Proppelant spent from liftoff until maxq
    real(8) oxidizer_spent, fuel_spent ! Oxidizer and fuel spent from liftoff until maxq
    real(8) oxidizer_mass, fuel_mass   ! First stage oxidizer and fuel masses at maxq 
    
    prop_spent = Rocket%stage(1)%m_dot * t_maxq

    fuel_spent = prop_spent * Rocket%stage(1)%f_fuel_oxi/(1.d0 + Rocket%stage(1)%f_fuel_oxi)
    oxidizer_spent = prop_spent * 1.d0/(1.d0 + Rocket%stage(1)%f_fuel_oxi)

    fuel_mass = Rocket%stage(1)%tank(1)%m_liq - fuel_spent
    oxidizer_mass = Rocket%stage(1)%tank(2)%m_liq - oxidizer_spent

    do tank_index=1, 2
        if (Rocket%stage(1)%tank(tank_index)%Geometry == 1) then       ! Cylindrical Tank

        else if (Rocket%stage(1)%tank(tank_index)%Geometry == 2) then  ! Spherical Tank
                
        else if (Rocket%stage(1)%tank(tank_index)%Geometry == 3) then  ! Toroidal Tank 
                
        end if
    end do
end subroutine